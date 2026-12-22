window.focusAtEnd = (field) ->
  return unless field
  field.focus(preventScroll: true)
  if field.selectionStart != null
    field.setSelectionRange(field.value.length, field.value.length)

$(document).one 'focusin', 'input[autofocus], textarea[autofocus]', ->
  window.focusAtEnd(this)

$(document).on 'shown.modal', '.modal', ->
  first = $(this).find('input:visible:enabled, textarea:visible:enabled, select:visible:enabled, .custom-select__control:visible').first()
  if first.is('textarea, input[type=text], input[type=tel], input[type=search], input[type=password]') && !first.prop('readonly')
    window.focusAtEnd(first[0])

window.init_input_with_prefix = ->
  $('.input-with-prefix').each ->
    input = $(this)

    return if input.siblings('.input-prefix').length

    prefix = input.data('prefix')
    return unless prefix

    prefix_position = input.data('prefix-position') || 'left'

    input.wrap("<div class=\"input-with-prefix-wrapper prefix-#{prefix_position}\"></div>")
    input.before("<span class=\"input-prefix\">#{prefix}</span>")

window.fix_text_area_height = ->
  textareas = document.querySelectorAll('textarea')

  for textarea in textareas
    do (textarea) ->

      set_height = ->
        textarea.style.height = 'auto'
        textarea.style.height = (textarea.scrollHeight + 5) + 'px'

      textarea.addEventListener 'input', set_height

window.fix_images_carousel_scroll = ->
  document.querySelectorAll('.images-carousel-thumbnails').forEach (el) ->

    el.addEventListener 'wheel', (e) ->

      if el.scrollWidth > el.clientWidth
        e.preventDefault()
        e.stopPropagation()
        el.scrollLeft += e.deltaY

    , { passive: false }

window.fix_images_carousel_scroll()

window.fix_table_scroll = ->
  document.querySelectorAll('.table-responsive').forEach (el) ->

    el.addEventListener 'wheel', (e) ->

      if el.scrollWidth > el.clientWidth
        e.preventDefault()
        e.stopPropagation()
        el.scrollLeft += e.deltaY

    , { passive: false }

set_active_sidebar_item = (url, show_loader = false) ->
  current_path = new URL(url, window.location.origin).pathname.replace(/\/$/, '') || '/'

  active_sidebar_item = null
  active_link_length = -1

  $('.sidebar-body .sidebar-item a[href]').each ->
    link_path = new URL($(this).attr('href'), window.location.origin).pathname.replace(/\/$/, '') || '/'

    if current_path == link_path || (link_path != '/' && current_path.indexOf(link_path + '/') == 0)
      if link_path.length > active_link_length
        active_sidebar_item = $(this).closest('.sidebar-item')
        active_link_length = link_path.length

  $('.sidebar-body .sidebar-item').removeClass('active')
  $('.sidebar-body .sidebar-item-loader').hide()
  $('.sidebar-body .sidebar-item-icon').show()

  if active_sidebar_item && active_sidebar_item.length
    active_sidebar_item.addClass('active')

    if show_loader
      active_sidebar_item.find('.sidebar-item-loader').show()
      active_sidebar_item.find('.sidebar-item-icon').hide()

window.destroyFilterSelects = ->
  $('.filtered-index select.custom-select-native').each ->
    $(this).data('customSelect')?.destroy()

window.initCustomSelects = ->
  $('.filtered-index select:not(.custom-select-native)').each ->
    # Restore the server selection even when the browser kept an unsaved form value.
    this.value = this.querySelector('option[selected]')?.value || ''
    options = { width: '100%', plainText: true }
    if this.id == 'per_page'
      options.autoPosition = true
      options.width = 68
      options.clearable = false
    if this.dataset.searchUrl
      options.url = this.dataset.searchUrl
      options.search = true
      options.loadOnOpen = true
    $(this).customSelect(options)

load_content = (url, push_history = true) ->
  set_active_sidebar_item(url, $('.sidebar-item-loader:visible').length > 0)

  $.ajax
    url: url
    dataType: 'html'
    success: (data, text_status, xhr) ->
      doc = new DOMParser().parseFromString(data, 'text/html')
      new_content = $(doc).find('#content')
      new_sidebar = $(doc).find('#sidebar')

      unless new_content.length
        $('.sidebar-item').removeClass('active')
        $('.sidebar-item-loader').hide()
        $('.sidebar-item-icon').show()
        return

      if new_sidebar.length
        unless $('#sidebar').length
          $('#content').before(new_sidebar)
      else
        $('#sidebar').remove()

      destroyFilterSelects()
      $('#content').replaceWith(new_content)

      actual_url = xhr.responseURL || url
      actual_path = new URL(actual_url, window.location.origin).pathname

      if push_history && window.location.pathname != actual_path
        history.pushState({ erp_core: true }, null, actual_url)

      set_active_sidebar_item(actual_url)
      initCustomSelects()
      fix_table_scroll()
      fix_images_carousel_scroll()
      fix_text_area_height()
      $('.images-carousel').each ->
        carousel = $(this)
        reset_images_carousel_timer(carousel) unless carousel.data('images-carousel-timer')

      $('input[type=date], .datepicker').datePicker()
      $('.datetime-picker').datetimePicker()

      $('.sidebar-item-loader').hide()
      $('.sidebar-item-icon').show()

      $('#sidebar').removeClass('show')
      $('.overlay').removeClass('show')
      $('body').removeClass('sidebar-open')

    error: ->
      $('.sidebar-item-loader').hide()
      $('.sidebar-item-icon').show()

open_pagination_input = (gap) ->
  return if gap.hasClass('input-open')

  gap.addClass('input-open')

  input = gap.find('.pagination-page-input')
  input.val('')
  input.focus()


apply_pagination_input = (gap) ->
  input = gap.find('.pagination-page-input')
  return unless input.length

  value = input.val().trim()

  if value
    entity = $('.table-position-editor').data('entity')
    page = parseInt(value, 10)
    total_pages = parseInt(gap.data('total-pages'), 10)

    if page >= 1 && page <= total_pages
      gap_loader = gap.find('.pagination-gap-loader')
      gap_icon = gap.find('.pagination-gap-icon')

      gap.addClass('disabled')
      gap_loader.show()
      gap_icon.hide()

      url = new URL(window.location.href)
      url.searchParams.set('page', page)

      input.val('')
      gap.removeClass('input-open')

      load_content(url.toString())

      setTimeout ->
        history.replaceState(history.state, null, window.location.pathname)
      , 100

      $.ajax
        url: "/table_settings/save_last_filter_value"
        method: "POST"
        data:
          entity: entity
          filters:
            page: page
        success: ->
          gap_loader.hide()
          gap_icon.show()

  input.val('')
  gap.removeClass('input-open')

$(document).on 'ajaxComplete', ->
  init_input_with_prefix()
  $('select:not(.default-select, .custom-select-native, .flatpickr-current-month select, .document-template-grid__font-family)').customSelect()

$(document).ready ->
  set_active_sidebar_item(window.location.href)
  initCustomSelects()
  fix_table_scroll()
  fix_images_carousel_scroll()
  fix_text_area_height()
  init_input_with_prefix()
  $('.images-carousel').each ->
    carousel = $(this)
    reset_images_carousel_timer(carousel)

  unless history.state?.erp_core?
    history.replaceState({ erp_core: false }, null, window.location.href)

  $(document).on 'click', '.back-btn', (e) ->
    e.preventDefault()

    return unless history.state?.erp_core

    window.history.back()

  $(document).on 'mouseenter', '.content-box-header-title .page-icon', ->
    return unless history.state?.erp_core

    header = $(this).closest('.content-box-header-title')
    back_btn = header.find('.back-btn')

    return unless back_btn.length

    header.addClass('hovered')

  $(document).on 'mouseleave', '.content-box-header-title', ->
    $(this).removeClass('hovered')

  $(document).on 'click', '.pagination-item.gap', (e) ->
    e.preventDefault()
    open_pagination_input($(this))

  $(document).on 'keydown keyup', '.pagination-page-input', (e) ->
    return unless e.key == 'Enter' || e.type == 'keyup'

    input = $(this)
    max = parseInt(input.attr('max'), 10)
    value = parseInt(input.val(), 10)

    if e.type == 'keyup' && value > max
      input.val(max)

    if e.type == 'keydown' && e.key == 'Enter'
      e.preventDefault()
      apply_pagination_input(input.closest('.pagination-item.gap'))

  $(document).on 'mousedown', (e) ->
    return if $(e.target).closest('.pagination-item.gap').length

    gap = $('.pagination-item.gap.input-open')

    apply_pagination_input(gap) if gap.length

  $(document).on 'click.sidebar', 'a.breadcrumbs-item', (e) ->
    e.preventDefault()

    url = $(this).attr('href')

    set_active_sidebar_item(url, true)
    load_content(url)


  $(document).on 'click.remote-link', 'a.remote-link', (e) ->
    e.preventDefault()

    url = $(this).attr('href')

    set_active_sidebar_item(url, true)
    load_content(url)


  $(document).on 'click.sidebar', '.sidebar-item a', (e) ->
    e.preventDefault()

    url = $(this).attr('href')

    set_active_sidebar_item(url, true)
    load_content(url)


  $(window).on 'popstate.sidebar', ->
    load_content(window.location.href, false)


  $(document).on 'click', '.filter-toggle', ->
    container = $(this).closest('.filter-container')

    $('.filter-container').not(container).removeClass('is-open')
    container.toggleClass('is-open')


  $(document).on 'click', (event) ->
    return if $(event.target).closest('.filter-container').length

    $('.filter-container').removeClass('is-open')


  $(document).on 'click', '.overlay', ->
    if window.innerWidth <= 767
      $('#sidebar').removeClass('show')
      $('.overlay').removeClass('show')
      $('body').removeClass('sidebar-open')


  $(document).on 'click', '.extra-sidebar-controls .extra-show-sidebar-btn', ->
    if window.innerWidth <= 767
      $('#sidebar').addClass('show')
      $('.overlay').addClass('show')
      $('body').addClass('sidebar-open')


  # $(document).on 'click', '.hide-show-sidebar', ->
  #   $('#sidebar').toggleClass('hide')
  #   $('.hide-show-sidebar-btn').toggle()

  #   sidebar_hidden = $('#sidebar').hasClass('hide')

  #   $.ajax
  #     url: "/user_settings/set_sidebar_state"
  #     type: 'POST'
  #     dataType: 'script'
  #     async: true
  #     data:
  #       sidebar_hidden: sidebar_hidden


  # $(document).on 'click', '.tabs a', (e) ->
  #   e.preventDefault()

  #   target = $(this).attr('href')

  #   $('.tab-pane').removeClass('active')
  #   $(target).addClass('active')

  #   $('.tabs li').removeClass('active')
  #   $(this).parent().addClass('active')


  filter_timeout = null

  $(document).on 'change', '.switch', (e) ->
    checkbox_switch = $(this)
    checkbox_switch.addClass('disabled')

    setTimeout ->
      checkbox_switch.removeClass('disabled')
    , 200

  $(document).on 'click', 'a.disabled', (e) ->
    e.preventDefault()
    e.stopPropagation()
    e.stopImmediatePropagation()
    false

  $(document).on 'click', '.copy-text', ->
    text = $(this).text().trim()
    message = $(this).data('message')
    description = $(this).data('description')

    navigator.clipboard.writeText(text)

    toastr.primary(message: $('body').data('clipboard'), description: $('body').data('copied'))

  $(document).on 'keyup change', 'input[min], input[max]', ->
    value = parseFloat($(this).val())
    max = parseFloat($(this).attr('max'))
    min = parseFloat($(this).attr('min'))

    if !isNaN(max) && value > max
      $(this).val(max)

    if !isNaN(min) && value < min
      $(this).val(min)

  breadcrumbs = document.querySelector('.breadcrumbs')
  breadcrumbs?.scrollLeft = breadcrumbs.scrollWidth