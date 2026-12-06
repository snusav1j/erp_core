$(document).on 'dblclick', '#units-list tr.unit-row', (e) ->
  unit_id = $(this).attr('data-unit-id')
  $.ajax
    url: "/units/edit_modal"
    type: 'GET'
    dataType: 'script'
    data:
      id: unit_id