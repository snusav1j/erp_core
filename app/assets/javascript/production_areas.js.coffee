$(document).on 'dblclick', '#production-areas-list tr.production-area-row', (e) ->
  production_area_id = $(this).attr('data-production-area-id')
  $.ajax
    url: "/production_areas/edit_modal",
    type: 'GET'
    dataType: 'script'
    data:
      id: production_area_id
