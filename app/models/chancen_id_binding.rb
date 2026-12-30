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

  validates :chancen_id, presence: true, uniqueness: true
  validates :user_id, uniqueness: true

  scope :active, -> { where(revoked_at: nil) }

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
end
