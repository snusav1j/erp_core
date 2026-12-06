$(document).on 'dblclick', '#products-list tr.product-row', (e) ->
  product_id = $(this).attr('data-product-id')
  $.ajax
    url: "/products/edit_modal"
    type: 'GET'
    dataType: 'script'
    data:
      id: product_id

$(document).on 'click', '#products-import-submit', (e) ->
  e.preventDefault()

  button = $(this)
  form = $('#products-import-form')[0]

  return if button.data('loading')

  unless form.checkValidity()
    form.reportValidity()
    return

  button.data('loading', true)
  button.html(button.data('disable-with')).prop('disabled', true)

  formData = new FormData(form)

  $.ajax
    url: form.action
    type: form.method
    data: formData
    processData: false
    contentType: false
    dataType: 'script'
    headers:
      'X-CSRF-Token': $('meta[name="csrf-token"]').attr('content')
    complete: ->
      button.html(button.data('original-text')).prop('disabled', false)
      button.data('loading', false)