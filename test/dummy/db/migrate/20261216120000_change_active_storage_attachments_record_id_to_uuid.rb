# Signals have uuid ids: a bigint record_id cast them to numbers, so their attachments showed on other signals
class ChangeActiveStorageAttachmentsRecordIdToUuid < ActiveRecord::Migration[7.1]
  def up
    execute "DELETE FROM active_storage_attachments"
    remove_index :active_storage_attachments, name: :index_active_storage_attachments_uniqueness
    remove_column :active_storage_attachments, :record_id
    add_column :active_storage_attachments, :record_id, :uuid, null: false
    add_index :active_storage_attachments, [:record_type, :record_id, :name, :blob_id], name: :index_active_storage_attachments_uniqueness, unique: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
