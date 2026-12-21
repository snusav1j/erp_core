module TableFiltersHelper
  def filter_input(key, label, type: :search, **options)
    name = "filters[#{key}]"
    id = "table_filter_#{key}"
    content_tag(:div, class: "filter-field filter-#{key}") do
      label_tag(id, label) + tag.input(type: type, name: name, id: id, value: @filters[key.to_s], **options)
    end
  end

  def filter_select(key, label, choices)
    id = "table_filter_#{key}"
    content_tag(:div, class: "filter-field filter-#{key}") do
      label_tag(id, label, id: "#{id}_label") + select_tag(
        "filters[#{key}]", options_for_select(choices, @filters[key.to_s]),
        include_blank: tgm(:all), id: id, autocomplete: 'off', data: { prompt: tgm(:all) }
      )
    end
  end

  def manager_filter
    filter_select(:manager_id, tm(Order, :manager_id), User.order(:last_name, :first_name).map { |user| [user.fullname, user.id] })
  end

  def payment_filter
    filter_select(:payment_status, tm(Order, :payment_status), Order.payment_statuses.keys.map { |key| [tm(Order, "payment_statuses.#{key}"), key] })
  end
end
