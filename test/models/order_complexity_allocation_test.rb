require "test_helper"

class OrderComplexityAllocationTest < ActiveSupport::TestCase
  self.fixture_table_names = []

  setup do
    @area = ProductionArea.create!(name: "Сборка")
    @client = Client.create!(name: "Клиент")
    @day = Date.current.next_weekday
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
    assert_equal @day.next_weekday, order.estimated_date
    assert_equal ["53.1".to_d, "0.9".to_d], order.complexity_allocations.order(:allocation_date).pluck(:complexity)
  end

  test "automatic booking from Friday or the weekend starts on Monday and skips a full Monday" do
    friday = Date.new(2026, 12, 25)
    monday = friday + 3
    order = build_order("32.45")

    (friday..friday + 2).each do |day|
      travel_to(day) do
        assert_equal({ monday => order.complexity }, OrderComplexityAllocation.plan(order))
      end
    end

    travel_to(friday) do
      assert OrderComplexityAllocation.update_order_estimated_date!(order: build_order(80), new_date: monday)
      assert order.calculate_estimated_date!
      assert_equal monday + 1, order.reload.estimated_date
    end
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
    travel_to Date.new(2026, 12, 23) # Wednesday
    thursday = Date.tomorrow
    friday = thursday + 1
    monday = thursday + 4
    fixed = build_order(60)
    fixed.calculate_estimated_date!
    full = build_order(80)
    assert OrderComplexityAllocation.update_order_estimated_date!(order: full, new_date: friday)
    order = build_order(70, type: :complex)
    assert_not order.calculate_estimated_date!
    plan = OrderComplexityAllocation.plan(order, start_date: thursday)
    assert_equal({ thursday => 20, monday => 50 }, plan)
    assert_nil order.reload.estimated_date
    assert OrderComplexityAllocation.update_order_estimated_date!(order: order, new_date: thursday)
    assert_equal monday, order.estimated_date
    assert_equal plan, OrderComplexityAllocation.plan(order, start_date: thursday)
    assert_not OrderComplexityAllocation.update_order_estimated_date!(order: order, new_date: friday)
    assert_equal plan, order.complexity_allocations.pluck(:allocation_date, :complexity).to_h
    assert_equal thursday, fixed.reload.estimated_date
  end

  test "a manual start uses available Friday capacity and carries only the remainder to Monday" do
    travel_to Date.new(2026, 12, 24)
    thursday = Date.current
    friday = thursday + 1
    monday = thursday + 4
    assert OrderComplexityAllocation.update_order_estimated_date!(order: build_order(60), new_date: friday)

    plan = OrderComplexityAllocation.plan(build_order("100.45"), start_date: thursday)
    assert_equal({ thursday => 80, friday => 20, monday => "0.45".to_d }, plan)
  end

  test "a manual weekend start uses the rest of that weekend but skips subsequent weekends" do
    travel_to Date.new(2026, 12, 25)
    saturday = Date.tomorrow
    sunday = saturday + 1
    order = build_order("960.45", type: :complex)

    [saturday, sunday].each do |start|
      plan = OrderComplexityAllocation.plan(order, start_date: start)
      assert_equal (start..sunday).to_a, plan.keys.select(&:on_weekend?)
      assert_equal order.complexity, plan.values.sum
      assert_equal "0.45".to_d, plan.values.last
    end
  end

  test "a manual Saturday start respects Sunday capacity and continues on Monday" do
    travel_to Date.new(2026, 12, 26)
    saturday = Date.current
    sunday = saturday + 1
    monday = saturday + 2
    order = build_order(100)

    assert OrderComplexityAllocation.update_order_estimated_date!(order: build_order(75), new_date: sunday)
    assert_equal({ saturday => 80, sunday => 5, monday => 15 }, OrderComplexityAllocation.plan(order, start_date: saturday))
    assert OrderComplexityAllocation.update_order_estimated_date!(order: build_order(5), new_date: sunday)
    assert_equal({ saturday => 80, monday => 20 }, OrderComplexityAllocation.plan(order, start_date: saturday))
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
