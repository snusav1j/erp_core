class ProductsController < ApplicationController
  def index
    @products = Product.includes(:unit).all
  end

  def show
    @product = Product.find(params[:id])
  end

  def new_modal
    @product = Product.new
    @units = Unit.all
    @warehouses = Warehouse.all
    respond_to :js
  end

  def import_modal
    @warehouses = Warehouse.all
    respond_to :js
  end

  def import
    file = params.dig(:product_import, :file)
    warehouse_id = params.dig(:product_import, :warehouse_id)

    @created_count = 0
    @import_errors = []
    @imported_products = []
    @imported_warehouse_stocks = []

    unless file.present? && File.extname(file.original_filename).downcase == '.xlsx'
      @import_errors << I18n.t('product_import.file_required')
      return respond_to(:js)
    end

    unless Warehouse.exists?(id: warehouse_id)
      @import_errors << I18n.t('product_import.warehouse_required')
      return respond_to(:js)
    end

    material = ActiveModel::Type::Boolean.new.cast(params.dig(:product_import, :material))
    create_movement = ActiveModel::Type::Boolean.new.cast(params.dig(:product_import, :create_movement))

    xlsx = Roo::Excelx.new(file.path)
    sheet = xlsx.sheet(0)

    8.upto(sheet.last_row) do |row_number|
      row = sheet.row(row_number)

      article = row[0].to_s.strip
      next if article.blank?

      name = row[1].to_s.strip
      texture_main = normalize_texture(row[2])
      texture_internal = normalize_texture(row[3])
      texture_external = normalize_texture(row[4])
      count = row[5]
      unit_short_name = row[6].to_s.strip

      begin
        if unit_short_name.blank?
          @import_errors << I18n.t('product_import.unit_required', row: row_number)
          next
        end

        unit = Unit.find_or_create_by!(short_name: unit_short_name)

        product = Product.new

        created = product.create_product(
          article: article,
          name: name,
          unit_id: unit.id,
          warehouse_id: warehouse_id,
          count: count,
          material: material,
          texture_main: texture_main,
          texture_internal: texture_internal,
          texture_external: texture_external,
          create_movement: create_movement
        )

        if created
          @created_count += 1
          @imported_products << product
          @imported_warehouse_stocks << product.warehouse_stocks.find_by!(warehouse_id: warehouse_id)
        else
          @import_errors << I18n.t('product_import.row_error', row: row_number, article: article,
                                   message: product.errors.full_messages.join(', '))
        end
      rescue ActiveRecord::RecordInvalid => e
        @import_errors << I18n.t('product_import.row_error', row: row_number, article: article,
                                   message: e.record.errors.full_messages.join(', '))
      rescue ActiveRecord::RecordNotUnique
        @import_errors << I18n.t('product_import.row_error', row: row_number, article: article,
                                   message: I18n.t('product_import.duplicate'))
      end
    end

    respond_to :js
  rescue StandardError => e
    @import_errors << I18n.t('product_import.file_error', message: e.message)
    respond_to :js
  end

  def edit_modal
    @product = Product.find(params[:id])
    @units = Unit.all
    respond_to :js
  end

  def create
    @product = Product.new
    @created = @product.create_product(**product_params.to_h.symbolize_keys)

    @products = Product if @created
    respond_to :js
  end

  def update
    @product = Product.find(params[:id])
    @updated = update_with_toastr(@product, update_product_params)

    @products = Product if @updated
    respond_to :js
  end

  def destroy
    @product = Product.find(params[:id])
    @destroyed = destroy_with_toastr(@product)

    @products = Product if @destroyed
    respond_to :js
  end

  private

  def product_params
    params.require(:product).permit(:article, :name, :unit_id, :material, :texture_main, :texture_internal, :texture_external, :warehouse_id, :count, :create_movement)
  end

  def update_product_params
    params.require(:product).permit(:article, :name, :unit_id, :material, :texture_main, :texture_internal, :texture_external)
  end

  def normalize_texture(value)
    value = value.to_s.strip
    value.present? && value != '_' ? value : nil
  end

end