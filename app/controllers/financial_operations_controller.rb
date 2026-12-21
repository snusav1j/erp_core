class FinancialOperationsController < ApplicationController
  include FilteredIndex

  FILTER_KEYS = %i[q payment_status min_amount max_amount].freeze

  private

  def filtered_records
    operations = FinancialOperation.all
    if @filters['q'] || @filters['payment_status']
      orders = Order.where(@filters.slice('payment_status'))
      orders = orders.matching_reference(search_pattern) if @filters['q']
      operations = operations.where(source_type: 'Order', source_id: orders.select(:id))
    end
    operations = operations.where('amount >= ?', @filters['min_amount'].to_d) if @filters['min_amount']
    operations = operations.where('amount <= ?', @filters['max_amount'].to_d) if @filters['max_amount']
    operations.order(created_at: :desc)
  end
end
