module ComplexityHelper
  def format_complexity(value)
    return if value.nil?

    number_with_precision(value, precision: 2, strip_insignificant_zeros: true, separator: '.', delimiter: '')
  end

  def load_ratio(load, capacity)
    "#{format_complexity(load)}/#{format_complexity(capacity)}"
  end

  # Send whole hundredths so the browser can add bookings without rounding errors.
  def schedule_calendar_data(order)
    {
      url: preview_order_complexity_allocations_path(id: order.id, source: params[:source], production_area_id: params[:production_area_id]),
      other_load: @other_load.transform_values { |amount| (amount * 100).to_i }.to_json,
      order_load: @order_load.transform_values { |amount| (amount * 100).to_i }.to_json,
      capacity: (order.production_area.daily_capacity * 100).to_i,
      today: Date.current.iso8601
    }
  end
end
