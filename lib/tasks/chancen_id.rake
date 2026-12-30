# Prototype-only helper to bind a Chancen ID to an existing user while there is
# no ISA identity feed. This is NOT a substitute for the trusted import
# described in the CID auth proposal: it performs no eligibility, provenance, or
# email-verification checks and must not be used to bind production identities.
namespace :chancen_id do
  desc "Bind a Chancen ID to an existing user: rake 'chancen_id:bind[user@example.com,CID123]'"
  task :bind, [ :email, :chancen_id ] => :environment do |_t, args|
    email = args[:email].to_s.strip.downcase
    cid = ChancenIdBinding.normalize(args[:chancen_id])
    abort "Usage: rake 'chancen_id:bind[email,chancen_id]'" if email.blank? || cid.blank?

    user = User.find_by(email: email)
    abort "No user with email #{email}" unless user

    begin
      ChancenIdBinding.bind!(user: user, chancen_id: cid, source: "prototype_rake")
    rescue ActiveRecord::RecordInvalid => e
      abort "Could not bind CID #{cid}: #{e.message}. If another user holds it, run chancen_id:revoke first."
    end

    puts "Bound CID #{cid} to #{email} (user #{user.id})"
  end

  desc "Revoke the active binding for a Chancen ID: rake 'chancen_id:revoke[CID123]'"
  task :revoke, [ :chancen_id ] => :environment do |_t, args|
    cid = ChancenIdBinding.normalize(args[:chancen_id])
    abort "Usage: rake 'chancen_id:revoke[chancen_id]'" if cid.blank?

    binding = ChancenIdBinding.active.find_by(chancen_id: cid)
    abort "No active binding for CID #{cid}" unless binding

    binding.revoke!
    puts "Revoked CID #{cid} from user #{binding.user_id}"
  end
end
