$(document).on 'dblclick', '#clients-list tr.client-row', (e) ->
  client_id = $(this).attr('data-client-id')
  $.ajax 
    url: "/clients/edit_modal",
    type: 'GET'
    dataType: 'script'
    data:
      id: client_id

clientCheckTimeout = null

$(document).on 'change keyup', '#client-existing-name', (e) ->
  clearTimeout(clientCheckTimeout)

  name = $(this).val()

  return if name.length > 0 && name.length < 3

  clientCheckTimeout = setTimeout =>
    $.ajax
      url: "/clients/check_existing_client"
      type: 'GET'
      dataType: 'script'
      data:
        name: name
  , 200