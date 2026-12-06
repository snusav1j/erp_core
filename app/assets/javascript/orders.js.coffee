$(document).on 'dblclick', '#orders-list tr.order-row', (e) ->
  order_id = $(this).attr('data-order-id')
  $.ajax
    url: "/orders/edit_modal",
    type: 'GET'
    dataType: 'script'
    data:
      id: order_id

$(document).on 'change', '#order_contract_client_card_id', (e) ->
  client_card_id = $(this).val()
  $.ajax
    url: "/client_cards/preview",
    type: 'GET'
    dataType: 'script'
    data:
      id: client_card_id