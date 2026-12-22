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
    assert_select ".index-filters select[data-prompt='Все']", count: 5
    patch filter_financial_operations_path, params: { filters: { min_amount: "1000", max_amount: "1500", q: "712" } }, xhr: true
    assert_response :success
    get financial_operations_path
    assert_select "#financial-operations-list tr", count: 1
    assert_select "#financial-operations-list td[colspan='2']", text: /712\z/
  end

  test "workload remembers the selected area and falls back after removal" do
    patch filter_order_complexity_allocations_path, params: { filters: { production_area_id: @other.id } }, xhr: true
    assert_response :success
    get order_complexity_allocations_path
    assert_select ".area-filter a[aria-current=true]", text: @other.name
    assert_select ".area-schedule", count: 0
    @other.destroy!
    get order_complexity_allocations_path
    assert_select ".area-filter a[aria-current=true]", text: "Все цеха"
    assert_empty @user.reload.user_setting.table_filters["order_complexity_allocations"]
  end

  test "a deleted area cannot silently hide orders matching the remaining filters" do
    patch filter_orders_path, params: { filters: { production_area_id: @other.id, q: "712" } }, xhr: true
    assert_response :success
    @other.destroy!

    get orders_path
    assert_equal({ "q" => "712" }, @user.reload.user_setting.table_filters["orders"])
    assert_select "#table_filter_q[value='712']"
    assert_select "#table_filter_production_area_id option[selected]", count: 0
    assert_select "#orders-list tr[data-order-id='#{@order.id}']"
  end

  test "missing client filter choices are ignored without clearing the search" do
    filters = { q: @client.name, manager_id: -1, client_type_id: -1 }
    patch filter_clients_path, params: { filters: filters }, xhr: true
    assert_response :success
    assert_equal({ "q" => @client.name }, @user.reload.user_setting.table_filters["clients"])
    get clients_path
    assert_select "#clients-list tr", count: 1
    assert_select "#clients-list td", text: @client.name
  end

  test "deleted manager and client type are removed from saved filters in each section" do
    manager = make_user("temporary")
    type = ClientType.create!(name: "Temporary")
    patch filter_clients_path, params: { filters: { q: @client.name, manager_id: manager.id, client_type_id: type.id } }, xhr: true
    patch filter_orders_path, params: { filters: { manager_id: manager.id, production_area_id: @area.id } }, xhr: true
    delete client_type_path(type), xhr: true
    assert_response :success
    assert_not ClientType.exists?(type.id)
    manager.destroy!

    get clients_path
    assert_select "#clients-list tr", count: 1
    get orders_path
    assert_select "#orders-list tr[data-order-id='#{@order.id}']"
    settings = @user.reload.user_setting.table_filters
    assert_equal({ "q" => @client.name }, settings["clients"])
    assert_equal({ "production_area_id" => @area.id.to_s }, settings["orders"])
  end

  test "a type still used by a client card remains a valid choice" do
    type = ClientType.create!(name: "Active")
    @client.client_cards.create!(first_name: "Example", client_type: type)
    patch filter_clients_path, params: { filters: { client_type_id: type.id } }, xhr: true
    assert_not type.destroy
    get clients_path
    assert_select "#table_filter_client_type_id option[selected][value='#{type.id}']"
    assert_select "#clients-list tr", count: 1
  end

  test "stale enum keys are removed on reload and rejected on submit" do
    UserSetting.save_filters!(@user, "orders", { "order_status" => "removed", "payment_status" => "unpaid" })
    UserSetting.save_filters!(@user, "financial_operations", { "payment_status" => "removed", "q" => "712" })
    get orders_path
    assert_select "#table_filter_payment_status option[selected][value='unpaid']"
    assert_select "#orders-list tr[data-order-id='#{@order.id}']"
    get financial_operations_path
    assert_select "#table_filter_q[value='712']"
    saved = @user.reload.user_setting.table_filters
    assert_equal({ "payment_status" => "unpaid" }, saved["orders"])
    assert_equal({ "q" => "712" }, saved["financial_operations"])

    patch filter_orders_path, params: { filters: { payment_status: "0", order_status: "removed", manager_id: "#{@user.id}x" } }, xhr: true
    assert_response :success
    assert_empty @user.reload.user_setting.table_filters["orders"]
  end

  test "reset persists across reload even with stale parameters or concurrent cleanup" do
    previous = { "q" => "712", "order_status" => "removed" }
    UserSetting.save_filters!(@user, "orders", previous)
    patch filter_orders_path(reset: 1), params: { filters: previous }, xhr: true
    assert_response :success
    UserSetting.save_filters!(@user, "orders", { "q" => "712" }, previous: previous)
    2.times do
      get orders_path
      assert_select ".index-filters[data-active=false]"
      assert_select ".filter-actions a[href=?]", filter_orders_path(reset: 1)
      assert_empty @user.reload.user_setting.table_filters["orders"]
    end
  end

  test "manager search returns matching names and only the selection is rendered on reload" do
    other = make_user("other")
    get search_options_users_path(context: "manager_filter", q: "oth тес"), xhr: true
    assert_equal [other.id], response.parsed_body["collection"].pluck("key")
    get search_options_users_path(context: "manager_filter", q: "other@example"), xhr: true
    assert_response :success
    assert_equal [{ "key" => other.id, "value" => other.fullname }], response.parsed_body["collection"]
    patch filter_clients_path, params: { filters: { manager_id: @user.id } }, xhr: true
    get clients_path
    assert_select "#table_filter_manager_id[data-search-url] option", count: 2
    assert_select "#table_filter_manager_id option[selected][value='#{@user.id}']", text: @user.fullname
    get orders_path
    assert_select "#table_filter_manager_id[data-search-url] option", count: 1
  end

  test "client, order and payment searches use the same main card and ignore secondary cards" do
    type = ClientType.create!(name: "Partner")
    main = @client.client_cards.create!(client_type: type, first_name: "Иван", last_name: "Тестов",
                                       middle_name: "Игоревич", phone: "+7 (999) 555-83-10",
                                       city: "Вологда", address: "Улица Новая", inn: "1234567890",
                                       kpp: "555667799", bik: "123000555", checking_account: "9876543210",
                                       correspondent_account: "2233445566", director_first_name: "Денис",
                                       director_last_name: "Карпов", director_middle_name: "Петрович")
    other = @client.client_cards.create!(client_type: type, first_name: "Secondary")
    FinancialOperation.create!(source: @order, amount: 1250)

    ["тестов иван", "Игоревич", "9995558310", "Вологда", "улица новая", "Partner",
     main.inn, main.kpp, main.bik, main.checking_account, main.correspondent_account,
     "Карпов Денис", "Петрович"].each do |query|
      assert_equal [@client.id], Client.matching_query(query).ids, query
    end
    assert_empty Client.matching_query("%")
    assert_empty Client.matching_query("_")
    assert_empty Order.matching_reference("Secondary")

    sections = [[filter_clients_path, clients_path], [filter_orders_path, orders_path],
                [filter_financial_operations_path, financial_operations_path]]
    sections.each do |endpoint, path|
      patch endpoint, params: { filters: { q: "9995558310" } }, xhr: true
      assert_response :success
      get path
      assert_select ".index-filters input[type=search]", count: 1
      assert_select "#filtered-count", text: "1"
    end
    other.set_main!
    sections.each do |endpoint, path|
      get path
      assert_select "#filtered-count", text: "0"
      patch endpoint, params: { filters: { q: "Secondary" } }, xhr: true
      get path
      assert_select "#filtered-count", text: "1"
    end
    assert_equal [@order.id], Order.matching_reference(@client.name).ids
    assert_equal [@order.id], Order.matching_reference("712").ids
  end

  test "production areas display all records even with a saved page size" do
    30.times { |i| ProductionArea.create!(name: "Area #{i}") }
    @user.create_user_setting!(table_per_page: { "ProductionArea" => 5 })
    get production_areas_path(page: 2, sort: "name")
    assert_select "#production-areas-list tr", count: 32
    assert_select "#filtered-count", text: "32"
    assert_select ".index-pagination, #per_page", count: 0
    assert_select "th[aria-sort=ascending] a[data-sort=name]"
    patch filter_production_areas_path, params: { per_page: 5 }, xhr: true
    assert_response :unprocessable_entity
  end

  test "page size persists independently by table and user and is not reset with filters" do
    31.times { |i| Client.create!(name: "Client #{i}", manager: @user) }
    get clients_path
    assert_select "#per_page option[selected][value='30']"
    assert_equal (5..50).step(5).to_a, css_select("#per_page option").map { |option| option["value"].to_i }
    assert_select "#clients-list tr", count: 30
    assert_select "#clients-table + .index-pagination .pagination + .index-page-size"
    assert_select ".table-responsive .index-pagination", count: 0
    assert_select "#filtered-count", text: "33"

    patch filter_clients_path, params: { filters: { q: "Client" } }, xhr: true
    patch filter_clients_path, params: { per_page: 5 }, xhr: true
    assert_response :success
    patch filter_orders_path, params: { per_page: 50 }, xhr: true
    patch filter_clients_path, params: { per_page: 6 }, xhr: true
    assert_response :unprocessable_entity
    assert_equal({ "Order" => 50, "Client" => 5 }, @user.reload.user_setting.table_per_page)

    get clients_path(page: 99)
    assert_select "#clients-list tr", count: 1
    assert_select "#filtered-count", text: "31"
    assert_select ".pagination [aria-current=page]", text: "7 / 7"
    patch filter_clients_path(reset: 1), xhr: true
    get clients_path
    assert_select "#clients-list tr", count: 5
    assert_select "#filtered-count", text: "33"
    sign_out @user
    sign_in make_user("separate")
    get clients_path
    assert_select "#per_page option[selected][value='30']"
  end

  test "complex orders can be filtered, sorted numerically across pages and reset" do
    [23, 55, 2, 100, 8, 77].each do |complexity|
      Order.create!(client: @client, production_area: @area, order_type: :cash, manager: @user,
                    complexity_type: :complex, complexity: complexity)
    end
    patch filter_orders_path, params: { filters: { complexity_type: "complex" } }, xhr: true
    patch filter_orders_path, params: { per_page: 5 }, xhr: true
    get orders_path
    assert_select "#table_filter_complexity_type option[selected][value=complex]"
    assert_select "#filtered-count", text: "6"
    assert_select "th.nosort a", count: 0
    assert_select "a[data-sort=order_status], a[data-sort=payment_status]", count: 0
    get css_select("a[data-sort=complexity]").first["href"]
    assert_select "#orders-list tr:first-child td:nth-child(12)", text: "2"
    assert_select "th[aria-sort=ascending] a[data-sort=complexity]"
    descending = css_select("a[data-sort=complexity]").first["href"]
    get css_select(".pagination a[rel=next]").first["href"]
    assert_select "#orders-list tr", count: 1
    assert_select "#orders-list tr td:nth-child(12)", text: "100"
    get descending
    assert_select "#orders-list tr:first-child td:nth-child(12)", text: "100"
    get orders_path(sort: "order_status")
    assert_select "th[aria-sort]", count: 0
    patch filter_orders_path, params: { filters: { complexity_type: "standart" } }, xhr: true
    get orders_path
    assert_select "#orders-list tr[data-order-id='#{@order.id}']"
  end

  test "all table header sorts work with joins and computed columns" do
    FinancialOperation.create!(source: @order, amount: 1250)
    @order.complexity_allocations.create!(allocation_date: Date.current, complexity: 5)
    get order_complexity_allocations_path(production_area_id: @area.id)
    assert_select ".area-schedule tbody .dop-title", count: 1
    assert_select ".area-schedule th.sortable", count: 0
    [clients_path, orders_path, financial_operations_path, production_areas_path].each do |path|
      get path
      links = css_select("th.sortable a").map { |link| link["href"] }
      assert_not_empty links
      links.each do |href|
        get href
        assert_response :success
        assert_select "th[aria-sort=ascending]"
      end
    end
    get clients_path(sort: "name")
    assert_select "#clients-list tr:first-child td:nth-child(2)", text: "Восток"
  end

  test "workload pages keep the entire day and its total together" do
    6.times { |n| @order.complexity_allocations.create!(allocation_date: Date.current + n, complexity: 5) }
    other = Order.create!(client: @client, production_area: @area, order_type: :cash, manager: @user)
    other.complexity_allocations.create!(allocation_date: Date.current, complexity: 10)
    patch filter_order_complexity_allocations_path, params: { per_page: 5 }, xhr: true
    get order_complexity_allocations_path
    assert_select ".dop-title", count: 5
    assert_select ".dop-title:first-child", text: /15\/160/
    get order_complexity_allocations_path(page: 2)
    assert_select ".dop-title", count: 1
  end

  test "saved page is clamped after deletion and reset on new filters or page size" do
    extra = 4.times.map { |i| Client.create!(name: "Client #{i}", manager: @user) }
    patch filter_clients_path, params: { per_page: 5 }, xhr: true
    get clients_path(page: 2), xhr: true
    get orders_path
    get clients_path
    assert_select "#clients-list tr", count: 1
    extra.last.destroy!
    get clients_path
    assert_select "#clients-list tr", count: 5
    assert_select ".pagination", count: 0
    Client.create!(name: "Another", manager: @user)
    get clients_path
    assert_select "#clients-list tr", count: 5
    get clients_path(page: 2)
    patch filter_clients_path, params: { filters: { q: @client.name } }, xhr: true
    get clients_path
    assert_select "#clients-list td", text: @client.name
    patch filter_clients_path(reset: 1), xhr: true
    get clients_path
    assert_select "#clients-list tr", count: 5
    get clients_path(page: 2)
    patch filter_clients_path, params: { per_page: 10 }, xhr: true
    get clients_path
    assert_select "#clients-list tr", count: 6
  end

  test "order details tolerate missing cards and reuse the contract action" do
    get orders_path
    assert_select "td:first-child a.remote-link[href=?]", order_path(@order)
    get order_path(@order)
    assert_response :success
    assert_select ".order-details .order-overview"
    type = ClientType.create!(name: "Test")
    card = @client.client_cards.create!(first_name: "Test", client_type: type)
    get order_path(@order)
    assert_select "a[href=?]", download_order_contract_order_path(@order, client_card_id: card.id)
    @client.client_cards.create!(first_name: "Second", client_type: type)
    get order_path(@order)
    assert_select "a[href=?][data-remote=true]", download_order_contract_modal_orders_path(id: @order.id)
  end

  test "page persists without previous settings and is separate from the query" do
    29.times { |i| Client.create!(name: "Example #{i}", manager: @user) }
    get clients_path(page: 2), xhr: true
    get clients_path
    assert_select "#clients-list tr", count: 1
    assert_select ".index-filters[data-active=false]"
    assert_equal 2, @user.reload.user_setting.table_filters.dig("clients", "page")
  end

  test "PDF links support inline preview and unsupported files keep direct downloads" do
    [["a.pdf", "application/pdf", "%PDF-1.4"], ["a.zip", "application/zip", "PK"]].each do |filename, mime, body|
      attachment = @order.attachments.build(name: filename, document_type: Attachment::TYPE_ALL)
      attachment.file.attach(io: StringIO.new(body), filename: filename, content_type: mime, identify: false)
      attachment.save!
    end
    get order_path(@order)
    assert_response :success
    assert_select ".order-files a[data-preview-url][data-mime='application/pdf']", count: 1
    assert_select ".order-files a[href*='disposition=attachment']:not([data-preview-url])", count: 1
    assert_select "#attachment-preview .modal-footer a"
  end

  private

  def make_user(name)
    User.create!(email: "#{name}@example.org", password: "exampleT3341", first_name: name, last_name: "Тестов")
  end
end
