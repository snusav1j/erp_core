module TableFiltersHelper
  def table_page_path(page, sort: @sort_params)
    url_for(action: :index, only_path: true, page: (@per_page ? page : nil), production_area_id: @area&.id, **sort)
  end

  def pagination_numbers
    numbers = [1, @page - 1, @page, @page + 1, @total_pages].uniq.select { |n| n.between?(1, @total_pages) }
    numbers.each_with_object([]) do |number, pages|
      if pages.last && number > pages.last + 1
        pages << (number == pages.last + 2 ? number - 1 : nil)
      end
      pages << number
    end
  end

  def sortable_header(key, label)
    active = @sort_params[:sort] == key.to_s
    descending = active && @sort_params[:direction] == 'desc'
    direction = active && !descending ? 'desc' : 'asc'
    icon = active ? (descending ? :arrow_down : :arrow_up) : :arrows_down_up
    state = descending ? 'descending' : 'ascending'
    url = table_page_path(1, sort: { sort: key, direction: direction })

    tag.th(class: 'sortable', scope: 'col', aria: { sort: active ? state : nil }) do
      link_to url, remote: true, data: { sort: key } do
        safe_join([label, ph_icon(icon)])
      end
    end
  end

  def filter_input(key, label, type: :search, **options)
    name = "filters[#{key}]"
    id = "table_filter_#{key}"
    content_tag(:div, class: "filter-field filter-#{key}") do
      label_tag(id, label) + tag.input(type: type, name: name, id: id, value: @filters[key.to_s], **options)
    end
  end

  def filter_select(key, label, choices, search_url: nil)
    id = "table_filter_#{key}"
    content_tag(:div, class: "filter-field filter-#{key}") do
      label_tag(id, label, id: "#{id}_label") + select_tag(
        "filters[#{key}]", options_for_select(choices, @filters[key.to_s]),
        include_blank: tgm(:all), id: id, autocomplete: 'off', data: { prompt: tgm(:all), search_url: search_url }
      )
    end
  end

  def manager_filter
    choices = @filter_manager ? [[@filter_manager.fullname, @filter_manager.id]] : []
    filter_select(:manager_id, tm(Order, :manager_id), choices,
                  search_url: search_options_users_path(context: 'manager_filter'))
  end

  def payment_filter
    filter_select(:payment_status, tm(Order, :payment_status), Order.payment_statuses.keys.map { |key| [tm(Order, "payment_statuses.#{key}"), key] })
  end
end
