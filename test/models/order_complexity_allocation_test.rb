require "test_helper"

class OrderComplexityAllocationTest < ActiveSupport::TestCase
  self.fixture_table_names = []

  setup do
    @area = ProductionArea.create!(name: "Сборка")
    @client = Client.create!(name: "Клиент")
    @day = Date.tomorrow
  end

  def build_order(amount, area: @area, type: :standart)
    Order.create!(client: @client, production_area: area, order_type: :cash,
                  order_status: :contract_signed, complexity: amount, complexity_type: type)
  end

  test "automatic booking only uses its own area and keeps fractional capacity" do
    other = ProductionArea.create!(name: "Раскрой", max_daily_load: 59, reserved_percent: 10)
    assert_equal "53.1".to_d, other.daily_capacity
    assert build_order(80).calculate_estimated_date!
    order = build_order(54, area: other)
    assert order.calculate_estimated_date!
    assert_equal @day + 1, order.estimated_date
    assert_equal ["53.1".to_d, "0.9".to_d], order.complexity_allocations.order(:allocation_date).pluck(:complexity)
  end

  test "fractional capacity rounds down to hundredths and protects the peak" do
    @area.update!(max_daily_load: "32.49", reserved_percent: 10)
    assert_equal "29.24".to_d, @area.reload.daily_capacity
    assert build_order("29.24").calculate_estimated_date!
    assert_not @area.update(max_daily_load: "32.48")
    assert_equal "32.49".to_d, @area.reload.max_daily_load
  end

  test "a hundredth can fill a day without a phantom allocation" do
    assert build_order("79.99").calculate_estimated_date!
    order = build_order("0.01")
    assert order.calculate_estimated_date!
    assert_equal @day, order.reload.estimated_date
    assert_equal ["0.01".to_d], order.complexity_allocations.pluck(:complexity)
    assert_raises(OrderComplexityAllocation::SchedulingError) do
      OrderComplexityAllocation.plan(build_order("0.1"), start_date: @day)
    end
  end

  test "manual preview skips full days and does not change any reservations" do
    fixed = build_order(60)
    fixed.calculate_estimated_date!
    full = build_order(80)
    assert OrderComplexityAllocation.update_order_estimated_date!(order: full, new_date: @day + 1)
    order = build_order(70, type: :complex)
    assert_not order.calculate_estimated_date!
    plan = OrderComplexityAllocation.plan(order, start_date: @day)
    assert_equal({ @day => 20, @day + 2 => 50 }, plan)
    assert_nil order.reload.estimated_date
    assert OrderComplexityAllocation.update_order_estimated_date!(order: order, new_date: @day)
    assert_equal @day + 2, order.estimated_date
    assert_equal plan, OrderComplexityAllocation.plan(order, start_date: @day)
    assert_not OrderComplexityAllocation.update_order_estimated_date!(order: order, new_date: @day + 1)
    assert_equal plan, order.complexity_allocations.pluck(:allocation_date, :complexity).to_h
    assert_equal @day, fixed.reload.estimated_date
  end

  test "stale preview cannot overwrite an existing booking" do
    order = build_order(60)
    OrderComplexityAllocation.update_order_estimated_date!(order: order, new_date: @day + 3)
    plan = OrderComplexityAllocation.plan(order, start_date: @day)
    expected = OrderComplexityAllocation.signature(order, plan)
    build_order(30).calculate_estimated_date!
    assert_not OrderComplexityAllocation.update_order_estimated_date!(order: order, new_date: @day, expected: expected)
    assert_equal @day + 3, order.reload.estimated_date
  end

  test "changing area frees the original booking and requires a new date" do
    order = build_order(80)
    order.calculate_estimated_date!
    assert_not @area.update(max_daily_load: 99)
    order.update!(production_area: ProductionArea.create!(name: "Цех 2"))
    assert_nil order.reload.estimated_date
    assert_empty order.complexity_allocations
    assert_not order.update(production_area: nil)
  end

  test "invalid capacities and missing complexity are rejected" do
    assert_not @area.update(reserved_percent: 100)
    assert_not @area.update(max_daily_load: "0.01", reserved_percent: 10)
    assert_not build_order(nil).calculate_estimated_date!
  end
end
