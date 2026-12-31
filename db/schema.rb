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

ActiveRecord::Schema[8.1].define(version: 2026_12_31_090000) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "catalog_products", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.text "description_de"
    t.string "drying_note"
    t.string "drying_note_de"
    t.string "hardness"
    t.string "image_alt"
    t.string "image_alt_de"
    t.string "key", null: false
    t.integer "position", default: 0, null: false
    t.string "subtitle"
    t.string "subtitle_de"
    t.string "template", null: false
    t.string "title", null: false
    t.string "title_de"
    t.string "type_label"
    t.string "type_label_de"
    t.datetime "updated_at", null: false
    t.boolean "custom_sizes", default: true, null: false
    t.integer "custom_width_min_mm"
    t.integer "custom_width_max_mm"
    t.integer "custom_height_min_mm"
    t.integer "custom_height_max_mm"
    t.integer "custom_length_min_mm"
    t.integer "custom_length_max_mm"
    t.index ["key"], name: "index_catalog_products_on_key", unique: true
  end

  create_table "catalog_variants", force: :cascade do |t|
    t.integer "amount_value"
    t.integer "catalog_product_id", null: false
    t.datetime "created_at", null: false
    t.string "grade"
    t.string "grade_de"
    t.integer "height_mm"
    t.boolean "in_stock", default: true, null: false
    t.string "key", null: false
    t.string "length_label"
    t.integer "position", default: 0, null: false
    t.integer "price_czk", null: false
    t.boolean "stacked", default: false, null: false
    t.datetime "updated_at", null: false
    t.string "variant_group"
    t.string "variant_label"
    t.string "variant_label_de"
    t.integer "width_mm"
    t.decimal "price_eur", precision: 10, scale: 2
    t.index ["catalog_product_id", "key"], name: "index_catalog_variants_on_catalog_product_id_and_key", unique: true
    t.index ["catalog_product_id"], name: "index_catalog_variants_on_catalog_product_id"
  end

  create_table "discount_codes", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.string "kind", default: "percent", null: false
    t.integer "min_order_czk"
    t.string "note"
    t.integer "times_used", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "usage_limit"
    t.date "valid_until"
    t.integer "value", null: false
    t.decimal "value_eur", precision: 10, scale: 2
    t.index ["code"], name: "index_discount_codes_on_code", unique: true
  end

  create_table "faq_categories", force: :cascade do |t|
    t.string "name", null: false
    t.string "name_de"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "faq_items", force: :cascade do |t|
    t.text "content"
    t.text "content_de"
    t.datetime "created_at", null: false
    t.string "image_path"
    t.string "title"
    t.string "title_de"
    t.datetime "updated_at", null: false
    t.integer "position", default: 0, null: false
  end

  create_table "faq_questions", force: :cascade do |t|
    t.integer "faq_category_id", null: false
    t.string "question", null: false
    t.string "question_de"
    t.text "answer"
    t.text "answer_de"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["faq_category_id"], name: "index_faq_questions_on_faq_category_id"
  end

  create_table "inquiries", force: :cascade do |t|
    t.string "city"
    t.datetime "created_at", null: false
    t.string "email"
    t.string "first_name"
    t.string "house_number"
    t.text "items_snapshot", null: false
    t.string "last_name"
    t.string "locale", default: "cs", null: false
    t.text "notes"
    t.string "phone"
    t.string "street"
    t.datetime "updated_at", null: false
    t.string "zip"
  end

  create_table "inquiry_form_options", force: :cascade do |t|
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.string "field", null: false
    t.integer "position", default: 0, null: false
    t.datetime "updated_at", null: false
    t.string "value", null: false
    t.string "value_de"
    t.index ["category", "field", "position"], name: "index_inquiry_form_options_on_category_and_field_and_position"
  end

  create_table "orders", force: :cascade do |t|
    t.string "billing_city"
    t.string "billing_country"
    t.string "billing_street"
    t.string "billing_zip"
    t.string "company_dic"
    t.string "company_ico"
    t.string "company_name"
    t.boolean "company_purchase", default: false, null: false
    t.datetime "created_at", null: false
    t.boolean "delivery_address_different", default: false, null: false
    t.string "delivery_city"
    t.string "delivery_country"
    t.integer "delivery_czk"
    t.integer "delivery_distance_km"
    t.string "delivery_street"
    t.string "delivery_zip"
    t.string "discount_code"
    t.integer "discount_czk"
    t.string "email"
    t.string "first_name"
    t.text "items_snapshot", null: false
    t.string "last_name"
    t.string "locale", default: "cs", null: false
    t.boolean "newsletter_opt_in", default: false, null: false
    t.string "payment_method"
    t.string "phone"
    t.string "shipping_method"
    t.integer "subtotal_czk", null: false
    t.integer "total_czk", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.json "vat_breakdown"
    t.integer "vat_czk", null: false
    t.string "vat_country"
    t.string "currency", default: "CZK", null: false
    t.json "eur_amounts"
    t.index ["user_id"], name: "index_orders_on_user_id"
  end

  create_table "pricelist_items", force: :cascade do |t|
    t.boolean "available", default: true, null: false
    t.string "category"
    t.datetime "created_at", null: false
    t.boolean "delivery_rate", default: false, null: false
    t.string "details"
    t.string "details_de"
    t.string "item_name"
    t.string "item_name_de"
    t.integer "position", default: 0, null: false
    t.string "price"
    t.string "price_de"
    t.string "subcategory"
    t.string "subcategory_de"
    t.datetime "updated_at", null: false
    t.string "hardness"
    t.index ["category", "position"], name: "index_pricelist_items_on_category_and_position"
  end

  create_table "products", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "image"
    t.string "link"
    t.text "text"
    t.text "text_de"
    t.string "title"
    t.string "title_de"
    t.datetime "updated_at", null: false
  end

  create_table "promos", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "feature_1"
    t.string "feature_1_de"
    t.string "feature_2"
    t.string "feature_2_de"
    t.string "feature_3"
    t.string "feature_3_de"
    t.string "link"
    t.string "price"
    t.string "price_de"
    t.string "title"
    t.string "title_de"
    t.datetime "updated_at", null: false
  end

  create_table "reviews", force: :cascade do |t|
    t.string "avatar"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.date "reviewed_on", null: false
    t.integer "stars", default: 5, null: false
    t.text "text", null: false
    t.datetime "updated_at", null: false
    t.index ["position"], name: "index_reviews_on_position"
  end

  create_table "services", force: :cascade do |t|
    t.string "button_path"
    t.string "button_text"
    t.string "button_text_de"
    t.text "content"
    t.text "content_de"
    t.datetime "created_at", null: false
    t.text "images"
    t.string "title"
    t.string "title_de"
    t.datetime "updated_at", null: false
  end

  create_table "sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.datetime "updated_at", null: false
    t.string "user_agent"
    t.integer "user_id", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.string "value", null: false
    t.index ["key"], name: "index_settings_on_key", unique: true
  end

  create_table "site_images", force: :cascade do |t|
    t.string "key", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_site_images_on_key", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "billing_city"
    t.string "billing_country"
    t.string "billing_street"
    t.string "billing_zip"
    t.string "company_dic"
    t.string "company_ico"
    t.string "company_name"
    t.boolean "company_purchase", default: false, null: false
    t.datetime "created_at", null: false
    t.boolean "delivery_address_different", default: false, null: false
    t.string "delivery_city"
    t.string "delivery_country"
    t.string "delivery_street"
    t.string "delivery_zip"
    t.string "email_address", null: false
    t.string "first_name"
    t.string "last_name"
    t.string "password_digest", null: false
    t.string "phone"
    t.string "role", default: "customer", null: false
    t.string "theme"
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  create_table "vat_rules", force: :cascade do |t|
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.boolean "prices_include_vat", default: true, null: false
    t.integer "rate_at", default: 20, null: false
    t.integer "rate_cz", default: 21, null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_vat_rules_on_category", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "catalog_variants", "catalog_products"
  add_foreign_key "faq_questions", "faq_categories"
  add_foreign_key "orders", "users"
  add_foreign_key "sessions", "users"
end
