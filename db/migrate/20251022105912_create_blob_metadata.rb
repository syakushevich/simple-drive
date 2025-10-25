class CreateBlobMetadata < ActiveRecord::Migration[8.1]
  def change
    create_table :blob_metadata do |t|
      t.string :external_id
      t.string :storage_backend
      t.integer :size

      t.timestamps
    end
    add_index :blob_metadata, :external_id, unique: true
  end
end
