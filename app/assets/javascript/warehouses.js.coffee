$(document).on 'dblclick', '#warehouses-list tr.warehouse-row', (e) ->
  warehouse_id = $(this).attr('data-warehouse-id')
  $.ajax
    url: "/warehouses/edit_modal"
    type: 'GET'
    dataType: 'script'
    data:
      id: warehouse_id