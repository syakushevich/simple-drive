class CreateApiTokens < ActiveRecord::Migration[8.1]
  def change
    create_table :api_tokens do |t|
      t.string :token
      t.string :description

      t.timestamps
    end
    add_index :api_tokens, :token, unique: true
  end
end
