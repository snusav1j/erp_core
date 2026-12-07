$(document).on 'click', 'tr.financial-operation-row', (e) ->
  return if $(e.target).closest('a, button, input, select, textarea, label').length

  financial_operation_id = $(this).attr('data-financial-operation-id')
  is_expanded = $(this).hasClass('is-expanded')

  $(this).toggleClass('is-expanded', !is_expanded)

  $("tr.financial-operation-payment-row[data-financial-operation-id='#{financial_operation_id}']").toggleClass('is-visible', !is_expanded)
