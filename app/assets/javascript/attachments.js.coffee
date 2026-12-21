$(document).on 'submit', '#attachment-form', (e) ->
  e.preventDefault()
  file_name = $('#attachment_name').val()
  form = $('#attachment-form')[0]
  formData = new FormData(form)
  button = $('.add-attachment-btn')

  if file_name != '' && file_name != null && file_name != undefined
    $.ajax
      url: form.action
      type: form.method
      data: formData
      processData: false
      contentType: false
      dataType: 'script'
      headers:
        'X-CSRF-Token': $('meta[name="csrf-token"]').attr('content')
  else
    toastr.danger({description: $('body').data('messages').filename_required})