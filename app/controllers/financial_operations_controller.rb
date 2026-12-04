class FinancialOperationsController < ApplicationController
  def index
    @financial_operations = FinancialOperation.order(created_at: :desc)
  end
end