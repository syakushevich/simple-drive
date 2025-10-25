class CreateDatabaseBlobs < ActiveRecord::Migration[8.1]
  def change
    create_table :database_blobs do |t|
      t.references :blob_metadata, null: false, foreign_key: true
      t.binary :data

      t.timestamps
    end
  end
end
