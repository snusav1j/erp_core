# The request selects a key only. SQL expressions and joins come from this list.
class TableSort
  MAIN_CARD = <<~SQL.freeze
    LEFT JOIN LATERAL (
      SELECT * FROM client_cards
      WHERE client_id = clients.id AND main
      ORDER BY last_name, first_name, id LIMIT 1
    ) AS card ON TRUE
  SQL
  OPERATION_ORDER = "LEFT JOIN orders ON financial_operations.source_type = 'Order' AND orders.id = financial_operations.source_id".freeze
  FULL_NAME = "NULLIF(TRIM(CONCAT_WS(' ', card.last_name, card.first_name, card.middle_name)), '')".freeze
  PAID = <<~SQL.squish.freeze
    COALESCE((SELECT SUM(amount) FROM financial_operation_payments
              WHERE financial_operation_id = financial_operations.id), 0)
  SQL

  COLUMNS = {
    'Client' => {
      'id' => 'clients.id',
      'name' => 'LOWER(clients.name)',
      'client_type' => ['LOWER(client_types.name)', MAIN_CARD, 'LEFT JOIN client_types ON client_types.id = card.client_type_id'],
      'full_name' => ["LOWER(#{FULL_NAME})", MAIN_CARD],
      'phone' => ['card.phone', MAIN_CARD],
      'address' => ['LOWER(card.address)', MAIN_CARD],
      'manager' => ['LOWER(users.last_name)', :manager]
    },
    'Order' => {
      'id' => 'orders.id',
      'order_number' => 'orders.order_number',
      'client' => ['LOWER(clients.name)', :client],
      'order_type' => 'orders.order_type',
      'order_amount' => 'orders.order_amount',
      'production_area' => ['LOWER(production_areas.name)', :production_area],
      'complexity' => 'orders.complexity',
      'estimated_date' => 'orders.estimated_date',
      'work_start_date' => 'orders.work_start_date',
      'final_date' => 'orders.final_date',
      'manager' => ['LOWER(users.last_name)', :manager]
    },
    'ProductionArea' => {
      'id' => 'production_areas.id',
      'name' => 'LOWER(production_areas.name)',
      'max_daily_load' => 'max_daily_load',
      'reserved_percent' => 'reserved_percent',
      'daily_capacity' => 'TRUNC(max_daily_load * (100 - reserved_percent) / 100, 2)'
    },
    'FinancialOperation' => {
      'basis' => 'financial_operations.source_type',
      'order_number' => ['orders.order_number', OPERATION_ORDER],
      'client' => ["LOWER(COALESCE(#{FULL_NAME}, clients.name))", OPERATION_ORDER,
                   'LEFT JOIN clients ON clients.id = orders.client_id', MAIN_CARD],
      'amount' => 'financial_operations.amount',
      'paid_amount' => PAID,
      'remaining_amount' => "financial_operations.amount - #{PAID}"
    },
    'OrderComplexityAllocation' => {
      'order' => ['COALESCE(orders.order_number, orders.id)', :order],
      'client' => ['LOWER(clients.name)', { order: :client }],
      'estimated_date' => ['orders.estimated_date', :order],
      'complexity' => 'order_complexity_allocations.complexity'
    }
  }.freeze

  attr_reader :params

  def initialize(records, key, direction)
    @records = records
    @column = COLUMNS.fetch(records.klass.name)[key]
    @params = @column ? { sort: key, direction: direction == 'desc' ? 'desc' : 'asc' } : {}
  end

  def apply
    return @records unless @column

    expression, *joins = Array(@column)
    scope = joins.reduce(@records) do |relation, join|
      join.is_a?(String) ? relation.joins(join) : relation.left_joins(join)
    end
    scope.reorder(Arel.sql("#{expression} #{params[:direction]} NULLS LAST"))
  end
end
