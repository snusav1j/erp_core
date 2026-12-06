class StockMovementsController < ApplicationController

  def index
    @stock_movements = StockMovement.includes(:warehouse, :destination_warehouse, :product).order(created_at: :desc)
  end

end