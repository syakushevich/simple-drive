# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2025_10_22_105942) do
  create_table "api_tokens", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "description"
    t.string "token"
    t.datetime "updated_at", null: false
    t.index ["token"], name: "index_api_tokens_on_token", unique: true
  end

  create_table "blob_metadata", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "external_id"
    t.integer "size"
    t.string "storage_backend"
    t.datetime "updated_at", null: false
    t.index ["external_id"], name: "index_blob_metadata_on_external_id", unique: true
  end

  create_table "database_blobs", force: :cascade do |t|
    t.integer "blob_metadata_id", null: false
    t.datetime "created_at", null: false
    t.binary "data"
    t.datetime "updated_at", null: false
    t.index ["blob_metadata_id"], name: "index_database_blobs_on_blob_metadata_id"
  end

  add_foreign_key "database_blobs", "blob_metadata", column: "blob_metadata_id"
end
