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

ActiveRecord::Schema[8.0].define(version: 2026_12_21_160000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "attachments", force: :cascade do |t|
    t.string "source_type", null: false
    t.bigint "source_id", null: false
    t.string "name", null: false
    t.text "comment"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "document_type"
    t.index ["source_type", "source_id"], name: "index_attachments_on_source"
  end

  create_table "client_cards", force: :cascade do |t|
    t.bigint "client_id", null: false
    t.bigint "client_type_id"
    t.string "first_name"
    t.string "last_name"
    t.string "middle_name"
    t.string "address"
    t.string "phone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "main", default: false
    t.string "inn"
    t.string "kpp"
    t.string "bik"
    t.string "checking_account"
    t.string "correspondent_account"
    t.string "city"
    t.string "director_first_name"
    t.string "director_last_name"
    t.string "director_middle_name"
    t.index ["client_id"], name: "index_client_cards_on_client_id"
    t.index ["client_type_id"], name: "index_client_cards_on_client_type_id"
  end

  create_table "client_types", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_client_types_on_name", unique: true
  end

  create_table "clients", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "manager_id"
    t.index ["manager_id"], name: "index_clients_on_manager_id"
  end

  create_table "financial_operation_payments", force: :cascade do |t|
    t.bigint "financial_operation_id", null: false
    t.decimal "amount", precision: 15, scale: 2, null: false
    t.text "comment"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["financial_operation_id"], name: "index_financial_operation_payments_on_financial_operation_id"
  end

  create_table "financial_operations", force: :cascade do |t|
    t.decimal "amount", precision: 15, scale: 2, null: false
    t.string "source_type", null: false
    t.bigint "source_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source_type", "source_id"], name: "index_financial_operations_on_source"
  end

  create_table "order_complexity_allocations", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.date "allocation_date", null: false
    t.decimal "complexity", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["allocation_date"], name: "index_order_complexity_allocations_on_allocation_date"
    t.index ["order_id", "allocation_date"], name: "index_order_complexity_allocations_on_order_and_date", unique: true
    t.index ["order_id"], name: "index_order_complexity_allocations_on_order_id"
  end

  create_table "orders", force: :cascade do |t|
    t.integer "order_status", null: false
    t.bigint "client_id", null: false
    t.integer "order_type", null: false
    t.integer "payment_status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "measurement_confirmed", default: false, null: false
    t.integer "order_number"
    t.decimal "order_amount", precision: 15, scale: 2
    t.boolean "calculation_confirmed", default: false, null: false
    t.date "estimated_date"
    t.date "work_start_date"
    t.date "final_date"
    t.datetime "contract_signed_date"
    t.bigint "manager_id"
    t.decimal "complexity", precision: 12, scale: 2
    t.integer "complexity_type", default: 0, null: false
    t.bigint "production_area_id", null: false
    t.index ["client_id"], name: "index_orders_on_client_id"
    t.index ["manager_id"], name: "index_orders_on_manager_id"
    t.index ["production_area_id"], name: "index_orders_on_production_area_id"
  end

  create_table "production_areas", force: :cascade do |t|
    t.string "name", null: false
    t.decimal "max_daily_load", precision: 12, scale: 2, default: "100.0", null: false
    t.integer "reserved_percent", default: 20, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_production_areas_on_name", unique: true
    t.check_constraint "reserved_percent >= 0 AND reserved_percent <= 99 AND (max_daily_load * (100 - reserved_percent)::numeric) >= 1::numeric", name: "production_areas_positive_capacity"
  end

  create_table "products", force: :cascade do |t|
    t.string "article"
    t.string "name"
    t.bigint "unit_id", null: false
    t.boolean "material"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "texture_main"
    t.string "texture_internal"
    t.string "texture_external"
    t.index ["unit_id"], name: "index_products_on_unit_id"
  end

  create_table "roles", force: :cascade do |t|
    t.string "name", null: false
    t.jsonb "permissions", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_roles_on_name", unique: true
  end

  create_table "stock_movements", force: :cascade do |t|
    t.bigint "warehouse_id", null: false
    t.bigint "destination_warehouse_id"
    t.bigint "product_id", null: false
    t.decimal "quantity", precision: 15, scale: 3, null: false
    t.string "movement_type", null: false
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["destination_warehouse_id"], name: "index_stock_movements_on_destination_warehouse_id"
    t.index ["product_id"], name: "index_stock_movements_on_product_id"
    t.index ["warehouse_id"], name: "index_stock_movements_on_warehouse_id"
  end

  create_table "table_filter_values", force: :cascade do |t|
    t.string "entity"
    t.string "column_key"
    t.text "value"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_table_filter_values_on_user_id"
  end

  create_table "task_assignees", force: :cascade do |t|
    t.bigint "task_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["task_id", "user_id"], name: "index_task_assignees_on_task_id_and_user_id", unique: true
    t.index ["task_id"], name: "index_task_assignees_on_task_id"
    t.index ["user_id"], name: "index_task_assignees_on_user_id"
  end

  create_table "tasks", force: :cascade do |t|
    t.bigint "parent_id"
    t.bigint "author_id", null: false
    t.string "task_title", null: false
    t.text "description"
    t.integer "status", default: 0, null: false
    t.integer "priority", default: 1, null: false
    t.boolean "requires_review", default: false, null: false
    t.datetime "start_at"
    t.datetime "deadline"
    t.datetime "completed_at"
    t.datetime "reviewed_at"
    t.decimal "work_duration", precision: 15, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_id"], name: "index_tasks_on_author_id"
    t.index ["parent_id"], name: "index_tasks_on_parent_id"
  end

  create_table "units", force: :cascade do |t|
    t.string "name"
    t.string "short_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "user_settings", force: :cascade do |t|
    t.bigint "user_id"
    t.boolean "hide_sidebar", default: false
    t.jsonb "table_per_page", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "table_filters", default: {}, null: false
    t.index ["user_id"], name: "index_user_settings_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "system_role"
    t.boolean "banned", default: false, null: false
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.string "phone"
    t.datetime "last_seen_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.bigint "role_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["banned"], name: "index_users_on_banned"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["phone"], name: "index_users_on_phone"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["role_id"], name: "index_users_on_role_id"
    t.index ["system_role"], name: "index_users_on_system_role"
  end

  create_table "warehouse_stocks", force: :cascade do |t|
    t.bigint "warehouse_id", null: false
    t.bigint "product_id", null: false
    t.decimal "quantity", precision: 15, scale: 3, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_warehouse_stocks_on_product_id"
    t.index ["warehouse_id", "product_id"], name: "index_warehouse_stocks_on_warehouse_id_and_product_id", unique: true
    t.index ["warehouse_id"], name: "index_warehouse_stocks_on_warehouse_id"
  end

  create_table "warehouses", force: :cascade do |t|
    t.string "name", null: false
    t.string "address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "client_cards", "clients"
  add_foreign_key "clients", "users", column: "manager_id"
  add_foreign_key "financial_operation_payments", "financial_operations"
  add_foreign_key "order_complexity_allocations", "orders"
  add_foreign_key "orders", "clients"
  add_foreign_key "orders", "production_areas"
  add_foreign_key "orders", "users", column: "manager_id"
  add_foreign_key "products", "units"
  add_foreign_key "stock_movements", "products"
  add_foreign_key "stock_movements", "warehouses"
  add_foreign_key "stock_movements", "warehouses", column: "destination_warehouse_id"
  add_foreign_key "table_filter_values", "users"
  add_foreign_key "task_assignees", "tasks"
  add_foreign_key "task_assignees", "users"
  add_foreign_key "warehouse_stocks", "products"
  add_foreign_key "warehouse_stocks", "warehouses"
end
