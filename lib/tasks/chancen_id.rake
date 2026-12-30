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

    binding = ChancenIdBinding.find_or_initialize_by(user: user)
    binding.chancen_id = cid
    binding.revoked_at = nil
    binding.binding_source = "prototype_rake"
    binding.save!

    puts "Bound CID #{cid} to #{email} (user #{user.id})"
  end
end
