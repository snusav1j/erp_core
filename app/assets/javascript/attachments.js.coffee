$(document).on 'submit', '#attachment-form', (e) ->
  e.preventDefault()

  form = $('#attachment-form')[0]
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