require "test_helper"

class TableFiltersTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  self.fixture_table_names = []

  setup do
    @user = make_user("first")
    sign_in @user
    @client = Client.create!(name: "Север", manager: @user)
    @area = ProductionArea.create!(name: "Сборка", max_daily_load: 200)
    @order = Order.create!(client: @client, production_area: @area, order_type: :cash, manager: @user,
                          order_status: :contract_signed, order_number: 712)
    @other = ProductionArea.create!(name: "Покраска")
    Client.create!(name: "Восток", manager: @user)
  end

  test "filters persist independently by user and section and can be reset" do
    patch filter_clients_path, params: { filters: { q: " Север ", unexpected: "ignored" } }, xhr: true
    assert_response :success
    assert_equal({ "q" => "Север" }, @user.reload.user_setting.table_filters["clients"])
    patch filter_orders_path, params: { filters: { production_area_id: @area.id } }, xhr: true
    assert_response :success
    get clients_path
    assert_select "#clients-list tr", count: 1
    assert_select "#table_filter_q[value='Север']"
    sign_out @user
    sign_in make_user("second")
    get clients_path
    assert_select "#clients-list tr", count: 2
    sign_out :user
    sign_in @user
    patch filter_clients_path, xhr: true
    assert_response :success
    get clients_path
    assert_select "#clients-list tr", count: 2
    get orders_path
    assert_select "#table_filter_production_area_id option[selected][value='#{@area.id}']"
  end

  test "hidden production area filters never restrict the list" do
    filters = { "q" => "missing", "min_capacity" => 500, "max_capacity" => 1, "reserved_percent" => 90 }
    UserSetting.save_filters!(@user, "production_areas", filters)
    get production_areas_path
    assert_select ".index-filters", count: 0
    assert_select "#production-areas-list tr", count: 2

    patch filter_production_areas_path, params: { filters: filters }, xhr: true
    assert_response :success
    assert_empty @user.reload.user_setting.table_filters["production_areas"]
  end

  test "order filters use area and status while payments use amount and reference" do
    another = Order.create!(client: @client, production_area: @other, order_type: :cash, manager: @user)
    FinancialOperation.create!(source: @order, amount: 1250)
    FinancialOperation.create!(source: another, amount: 500)
    patch filter_orders_path, params: { filters: { production_area_id: @area.id, order_status: "contract_signed" } }, xhr: true
    assert_response :success
    get orders_path
    assert_select "#orders-list tr", count: 1
    assert_select "#table_filter_production_area_id option[selected][value='#{@area.id}']", text: @area.name
    assert_select "#table_filter_order_status option[selected][value='contract_signed']"
    assert_select ".index-filters select.default-select", count: 0
    assert_select ".index-filters select[data-prompt='Все']", count: 4
    patch filter_financial_operations_path, params: { filters: { min_amount: "1000", max_amount: "1500", q: "712" } }, xhr: true
    assert_response :success
    get financial_operations_path
    assert_select "#financial-operations-list tr", count: 1
    assert_select "#financial-operations-list td", text: "712"
  end

  test "workload remembers the selected area and falls back after removal" do
    patch filter_order_complexity_allocations_path, params: { filters: { production_area_id: @other.id } }, xhr: true
    assert_response :success
    get order_complexity_allocations_path
    assert_select ".area-schedule", count: 1
    assert_select ".area-schedule h3", text: "Покраска"
    @other.destroy!
    get order_complexity_allocations_path
    assert_select ".area-filter a[aria-current=true]", text: "Все цеха"
  end

  private

  def make_user(name)
    User.create!(email: "#{name}@example.org", password: "exampleT3341", first_name: name, last_name: "Тестов")
  end
end
