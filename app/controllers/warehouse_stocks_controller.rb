class WarehouseStocksController < ApplicationController

  def index
    @warehouse_stocks = WarehouseStock.includes(:warehouse, :product).order(:warehouse_id, :product_id)
  end

end