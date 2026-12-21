require "test_helper"

class OrderSchedulingTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  self.fixture_table_names = []

  setup do
    @manager = User.create!(email: "schedule@example.org", first_name: "Иван", last_name: "Тестов", password: "exampleT3341")
    sign_in @manager
    @area = ProductionArea.create!(name: "Сборка")
    @attributes = { client_id: Client.create!(name: "Клиент").id, order_type: "cash", complexity: 90 }
  end

  test "order form requires an area and cannot assign estimated date directly" do
    assert_no_difference "Order.count" do
      post orders_path, params: { order: @attributes }, xhr: true
      assert_response :success
    end

    assert_difference "Order.count" do
      post orders_path, params: { order: @attributes.merge(production_area_id: @area.id, estimated_date: Date.tomorrow) }, xhr: true
      assert_response :success
    end
    assert_equal @area, Order.last.production_area
    assert_nil Order.last.estimated_date
  end

  test "fractional complexity survives creation, editing, preview, confirmation and summary" do
    travel_to Date.new(2026, 12, 24) # Thursday
    post orders_path, params: { order: @attributes.merge(production_area_id: @area.id, complexity: "32.4") }, xhr: true
    assert_response :success
    order = Order.last
    assert_equal "32.4".to_d, order.complexity
    patch order_path(order), params: { order: { complexity: "32.45" } }, xhr: true
    assert_response :success
    assert_equal "32.45".to_d, order.reload.complexity
    order.update!(order_status: :contract_signed, manager: @manager)
    other = Order.create!(@attributes.merge(production_area: @area, order_status: :contract_signed, complexity: "47.6"))
    assert OrderComplexityAllocation.update_order_estimated_date!(order: other, new_date: Date.tomorrow)

    params = { id: order.id, start_date: Date.tomorrow.iso8601 }
    get preview_order_complexity_allocations_path, params: params
    assert_response :success
    assert_select ".schedule-bookings tfoot strong", text: "47.6/80"
    assert_select ".schedule-portions tbody strong", text: "+32.4"
    assert_select ".schedule-portions tbody strong", text: "+0.05"
    expected = css_select('input[name=expected]').first['value']
    patch move_order_estimated_date_order_complexity_allocations_path, params: params.merge(expected: expected), xhr: true
    assert_response :success
    assert_equal Date.tomorrow.next_weekday, order.reload.estimated_date
    assert_equal order.complexity, order.complexity_allocations.sum(:complexity)

    get order_complexity_allocations_path
    assert_select ".area-schedule td", text: "0.05/80"
    assert_select ".area-schedule strong", text: "80/80"
  end

  test "moving an order shows its own load separately and reuses its capacity in the preview" do
    attributes = @attributes.merge(production_area: @area, order_status: :contract_signed, manager: @manager)
    other = Order.create!(attributes.merge(complexity: 10))
    order = Order.create!(attributes)
    assert other.calculate_estimated_date!
    assert order.calculate_estimated_date!

    get move_order_estimated_date_modal_order_complexity_allocations_path, params: { id: order.id }, xhr: true
    assert_response :success
    calendar = CGI.unescapeHTML(response.body)
    assert_not_includes calendar, "schedule-order-note"
    own_load = JSON.parse(calendar[/data-order-load=[^{]*(\{[^}]*\})/, 1])
    other_load = JSON.parse(calendar[/data-other-load=[^{]*(\{[^}]*\})/, 1])
    first_day = Date.current.next_weekday
    assert_equal({ first_day.iso8601 => 7000, first_day.next_weekday.iso8601 => 2000 }, own_load)
    assert_equal({ first_day.iso8601 => 1000 }, other_load)

    get preview_order_complexity_allocations_path, params: { id: order.id, start_date: first_day.iso8601 }
    assert_response :success
    assert_select '.schedule-bookings tfoot strong', text: '10/80'
    assert_select '.schedule-portions tr:first-child strong', text: '+70'
    assert_equal first_day.next_weekday, order.reload.estimated_date
  end

  test "automatic scheduling skips the weekend but a manual Saturday start can finish on Sunday" do
    travel_to Date.new(2026, 12, 24) # Thursday
    order = Order.create!(@attributes.merge(production_area: @area, order_status: :contract_signed, manager: @manager))
    friday = Date.tomorrow
    saturday = friday + 1
    sunday = friday + 2
    monday = friday + 3

    automatic = { id: order.id, automatic: 1 }
    get preview_order_complexity_allocations_path, params: automatic
    assert_response :success
    assert_select ".schedule-portions tbody tr", count: 2
    assert_select ".schedule-portions tbody tr:first-child td:first-child", text: friday.strftime("%d.%m.%Y")
    assert_select ".schedule-result strong", text: monday.strftime("%d.%m.%Y")
    assert_empty order.complexity_allocations
    expected = css_select("input[name=expected]").first["value"]
    patch move_order_estimated_date_order_complexity_allocations_path, params: automatic.merge(expected: expected), xhr: true
    assert_response :success
    assert_equal monday, order.reload.estimated_date
    assert_equal({ friday => 80, monday => 10 }, order.complexity_allocations.pluck(:allocation_date, :complexity).to_h)

    manual = { id: order.id, start_date: saturday.iso8601 }
    get preview_order_complexity_allocations_path, params: manual
    assert_response :success
    assert_select ".schedule-choice strong", text: saturday.strftime("%d.%m.%Y")
    assert_select ".schedule-result strong", text: sunday.strftime("%d.%m.%Y")
    assert_select ".schedule-portions tbody tr", count: 2
    assert_equal({ friday => 80, monday => 10 }, order.complexity_allocations.pluck(:allocation_date, :complexity).to_h)
    assert_equal monday, order.reload.estimated_date
    expected = css_select("input[name=expected]").first["value"]
    patch move_order_estimated_date_order_complexity_allocations_path, params: manual.merge(expected: expected), xhr: true
    assert_response :success
    assert_equal sunday, order.reload.estimated_date
    assert_equal({ saturday => 80, sunday => 10 }, order.complexity_allocations.pluck(:allocation_date, :complexity).to_h)
  end

  test "preview and confirmation distinguish the same day number across new year" do
    travel_to Date.new(2026, 12, 21)
    december = Date.new(2026, 12, 30)
    january = december.next_month
    attributes = @attributes.merge(production_area: @area, order_status: :contract_signed, manager: @manager)
    other = Order.create!(attributes.merge(complexity: 42))
    order = Order.create!(attributes.merge(complexity: 100))
    assert OrderComplexityAllocation.update_order_estimated_date!(order: other, new_date: december)

    get preview_order_complexity_allocations_path, params: { id: order.id, start_date: december.iso8601 }
    assert_response :success
    assert_select ".schedule-bookings tfoot strong", text: "42/80"
    assert_select ".schedule-portions tbody tr:first-child strong", text: "+38"

    params = { id: order.id, start_date: january.iso8601 }
    get preview_order_complexity_allocations_path, params: params
    assert_response :success
    assert_select ".schedule-choice strong", text: january.strftime("%d.%m.%Y")
    assert_select ".schedule-bookings tfoot strong", text: "0/80"
    assert_select ".schedule-portions tbody tr:first-child strong", text: "+80"
    expected = css_select("input[name=expected]").first["value"]
    patch move_order_estimated_date_order_complexity_allocations_path, params: params.merge(expected: expected), xhr: true
    assert_response :success
    assert_equal january + 1, order.reload.estimated_date
    assert_equal({ january => 80, january + 1 => 20 }, order.complexity_allocations.pluck(:allocation_date, :complexity).to_h)
    assert_equal [[december, 42]], other.complexity_allocations.pluck(:allocation_date, :complexity)
  end

  test "complex orders require a manual preview and confirmation" do
    travel_to Date.new(2026, 12, 24) # Thursday
    order = Order.create!(@attributes.merge(production_area: @area, order_status: :contract_signed, complexity_type: :complex, manager: @manager))
    get preview_order_complexity_allocations_path, params: { id: order.id, automatic: 1 }
    assert_response :unprocessable_entity
    patch move_order_estimated_date_order_complexity_allocations_path, params: { id: order.id, automatic: 1, expected: "invalid" }, xhr: true
    assert_nil order.reload.estimated_date

    params = { id: order.id, start_date: Date.tomorrow.iso8601 }
    get preview_order_complexity_allocations_path, params: params
    assert_response :success
    assert_select ".schedule-choice", text: /Выбрано/
    assert_select ".schedule-bookings tbody", text: /Других заказов нет/
    assert_select ".schedule-portions tbody tr", count: 2
    assert_select ".schedule-result strong", text: Date.tomorrow.next_weekday.strftime("%d.%m.%Y")
    assert_empty order.complexity_allocations
    expected = css_select('input[name=expected]').first['value']
    patch move_order_estimated_date_order_complexity_allocations_path, params: params.merge(expected: expected), xhr: true
    assert_response :success
    assert_equal Date.tomorrow.next_weekday, order.reload.estimated_date
    assert_equal 90, order.complexity_allocations.sum(:complexity)
  end
end
