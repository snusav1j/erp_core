$(document).on('ajax:beforeSend', '.index-filters, .area-filter a', function (event, xhr) {
  const panel = $(this).closest('.filtered-index');
  panel.attr('aria-busy', 'true');
  xhr.fail(function () {
    panel.find('.filter-error').text($('body').data('messages').filter_failed);
  }).always(function () {
    panel.removeAttr('aria-busy');
  });
});

// Existing CRUD responses update a single row. A changed row can enter or leave
// a filtered result, so ask the server to apply the saved criteria again.
$(document).on('ajaxSuccess', function (_, xhr, request) {
  const panel = $('.filtered-index:has(.filtered-empty)');
  if (!panel.length) return;
  const path = new URL(request.url, window.location.href).pathname;
  const list = panel.data('url');
  const related = (list === '/clients' && path.startsWith('/client_cards')) ||
    (list === '/financial_operations' && path.startsWith('/financial_operation_payments'));
  if (!related && path !== list && !path.startsWith(list + '/')) return;
  if (path.endsWith('/filter')) return;
  if (request.type === 'GET' && !/\/(in_work|confirm_measurement|confirm_calculation|set_main)$/.test(path)) return;

  if (panel.find('.index-filters').data('active')) {
    $.getScript(list).fail(() => panel.find('.filter-error').text($('body').data('messages').refresh_failed));
  } else {
    $('#filtered-count').text(panel.find('tbody > tr:not(.nested-tr)').length);
  }
});
