# frozen_string_literal: true

# Binds a Chancen ID (CID) to a Companion user as a second sign-in identifier.
# The CID is Chancen's authoritative person identifier; Rails only resolves it
# to a local User and then runs the exact same password/MFA/token path as email
# sign-in. See docs/companion-cid-auth-architecture (proposal).
class ChancenIdBinding < ApplicationRecord
  include Encryptable

  # Deterministic so the unique index and lookups work on the ciphertext, the
  # same pattern MobileDevice uses for device_id. Falls back to plaintext when
  # encryption is not configured (self-hosted/dev), like every other `encrypts`
  # declaration in the app.
  if encryption_ready?
    encrypts :chancen_id, deterministic: true
  end

  belongs_to :user

  scope :active, -> { where(revoked_at: nil) }

  # Only active bindings are exclusive. Revoked rows stay as an audit trail and
  # must not block a CID from moving to the right user, or a user from
  # receiving a corrected CID.
  validates :chancen_id, presence: true
  validates :chancen_id, uniqueness: { conditions: -> { active } }, unless: :revoked?
  validates :user_id, uniqueness: { conditions: -> { active } }, unless: :revoked?

  # Single normalization chokepoint. Treat the CID as an opaque string to
  # preserve leading zeros; strip surrounding whitespace and upcase so trivially
  # different inputs resolve to the same binding.
  #
  # PROTOTYPE: the exact rules (case sensitivity, allowed characters, maximum
  # length) are unconfirmed with Chancen. Import, lookup, activation, and
  # throttling must all use this method — change the rules here and nowhere
  # else. The Rack::Attack throttle inlines the same strip/upcase; keep them in
  # sync.
  def self.normalize(raw)
    raw.to_s.strip.upcase.presence
  end

  # Resolve a raw CID to its bound, non-revoked user, or nil. Returns nil for a
  # blank or unknown CID without raising.
  def self.active_user_for(raw)
    normalized = normalize(raw)
    return nil unless normalized

    active.find_by(chancen_id: normalized)&.user
  end

  # Bind a CID to a user, revoking the user's previous binding if it differs.
  # Raises ActiveRecord::RecordInvalid when the CID is active on another user:
  # moving it requires revoking that binding first, so it can't happen silently.
  def self.bind!(user:, chancen_id:, source:)
    normalized = normalize(chancen_id)

    transaction do
      current = active.find_by(user: user)
      next current if current && current.chancen_id == normalized

      current&.revoke!
      create!(user: user, chancen_id: normalized, binding_source: source)
    end
  end

  def revoked?
    revoked_at.present?
  end

  def revoke!
    update!(revoked_at: Time.current) unless revoked?
  end
end
