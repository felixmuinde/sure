class ScopeChancenIdBindingUniquenessToActive < ActiveRecord::Migration[8.1]
  def up
    remove_index :chancen_id_bindings, :chancen_id
    remove_index :chancen_id_bindings, :user_id

    add_index :chancen_id_bindings, :chancen_id, unique: true, where: "revoked_at IS NULL",
      name: "index_chancen_id_bindings_on_active_chancen_id"
    add_index :chancen_id_bindings, :user_id, unique: true, where: "revoked_at IS NULL",
      name: "index_chancen_id_bindings_on_active_user_id"
    # The partial index can't serve user deletion, which looks up revoked rows too.
    add_index :chancen_id_bindings, :user_id
  end

  # Fails if a CID or user has more than one binding by then: restoring full
  # uniqueness would mean discarding audit history.
  def down
    remove_index :chancen_id_bindings, :user_id, name: "index_chancen_id_bindings_on_user_id"
    remove_index :chancen_id_bindings, name: "index_chancen_id_bindings_on_active_user_id"
    remove_index :chancen_id_bindings, name: "index_chancen_id_bindings_on_active_chancen_id"

    add_index :chancen_id_bindings, :user_id, unique: true
    add_index :chancen_id_bindings, :chancen_id, unique: true
  end
end
