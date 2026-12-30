class CreateChancenIdBindings < ActiveRecord::Migration[8.1]
  def change
    create_table :chancen_id_bindings, id: :uuid do |t|
      # One CID per user: the unique index on user_id enforces it at the
      # database, matching the model's user_id uniqueness validation.
      t.references :user, null: false, type: :uuid, foreign_key: true, index: { unique: true }

      # Stored deterministically encrypted when AR encryption is configured, so
      # this unique index enforces one-user-per-CID on the ciphertext.
      t.string :chancen_id, null: false

      # Provenance for corrections/audits. "prototype_rake" marks a binding made
      # by the prototype helper rather than a trusted ISA import.
      t.string :binding_source, null: false, default: "manual"

      # Soft-revocation so a mistaken binding can be withdrawn without losing the
      # audit trail; revoked rows are excluded from sign-in lookups.
      t.datetime :revoked_at

      t.timestamps
    end

    add_index :chancen_id_bindings, :chancen_id, unique: true
  end
end
