$(document).on 'dblclick', 'tr.financial-operation-payment-row', (e) ->
  financial_operation_payment_id = $(this).attr('data-financial-operation-payment-id')
  console.log(financial_operation_payment_id)
  $.ajax
    url: "/financial_operation_payments/edit_modal"
    type: 'GET'
    dataType: 'script'
    data:
      id: financial_operation_payment_id