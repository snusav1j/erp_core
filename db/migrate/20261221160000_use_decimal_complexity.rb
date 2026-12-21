class UseDecimalComplexity < ActiveRecord::Migration[8.0]
  CONSTRAINT = "production_areas_positive_capacity"

  def up
    remove_check_constraint :production_areas, name: CONSTRAINT
    change_column :orders, :complexity, :decimal, precision: 12, scale: 2
    change_column :order_complexity_allocations, :complexity, :decimal, precision: 12, scale: 2
    change_column :production_areas, :max_daily_load, :decimal, precision: 12, scale: 2
    add_check_constraint :production_areas,
                         "reserved_percent BETWEEN 0 AND 99 AND max_daily_load * (100 - reserved_percent) >= 1",
                         name: CONSTRAINT
  end

  def down
    %w[orders order_complexity_allocations production_areas].each do |table|
      column = table == "production_areas" ? "max_daily_load" : "complexity"
      if select_value("SELECT 1 FROM #{table} WHERE #{column} <> trunc(#{column}) LIMIT 1")
        raise ActiveRecord::IrreversibleMigration, "Fractional values exist in #{table}.#{column}"
      end
    end

    remove_check_constraint :production_areas, name: CONSTRAINT
    change_column :orders, :complexity, :integer
    change_column :order_complexity_allocations, :complexity, :integer
    change_column :production_areas, :max_daily_load, :integer
    add_check_constraint :production_areas,
                         "reserved_percent BETWEEN 0 AND 99 AND max_daily_load::bigint * (100 - reserved_percent) >= 100",
                         name: CONSTRAINT
  end
end
