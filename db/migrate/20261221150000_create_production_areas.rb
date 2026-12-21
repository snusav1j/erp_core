class CreateProductionAreas < ActiveRecord::Migration[8.0]
  def up
    create_table :production_areas do |t|
      t.string :name, null: false, index: { unique: true }
      t.integer :max_daily_load, null: false, default: 100
      t.integer :reserved_percent, null: false, default: 20
      t.timestamps
      t.check_constraint "reserved_percent BETWEEN 0 AND 99 AND max_daily_load::bigint * (100 - reserved_percent) >= 100",
                         name: "production_areas_positive_capacity"
    end

    add_reference :orders, :production_area, foreign_key: true
    execute <<~SQL
      WITH initial_area AS (
        INSERT INTO production_areas (name, created_at, updated_at)
        VALUES (#{connection.quote(I18n.t!('activerecord.attributes.production_area.initial_name', locale: :ru))}, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP) RETURNING id
      )
      UPDATE orders SET production_area_id = (SELECT id FROM initial_area)
    SQL
    change_column_null :orders, :production_area_id, false
  end

  def down
    remove_reference :orders, :production_area, foreign_key: true
    drop_table :production_areas
  end
end
