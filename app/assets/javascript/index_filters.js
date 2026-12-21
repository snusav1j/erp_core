$(document).on('change', '.index-page-size select', function () {
  $(this.form).trigger('submit');
});

$(document).on('ajax:beforeSend', '.index-filters, .area-filter a, .index-page-size, .index-pagination a, .sortable a', function (event, xhr) {
  const panel = $(this).closest('.filtered-index');
  panel.attr('aria-busy', 'true');
  if ($(this).closest('.index-pagination').length) {
    xhr.done(function () {
      const table = panel.find('[data-refresh-url]')[0];
      const body = panel.closest('.content-box-body')[0];
      if (table && body && table.getBoundingClientRect().top < body.getBoundingClientRect().top) {
        table.scrollIntoView({ block: 'start' });
      }
    });
  }
  xhr.fail(function () {
    panel.find('.filter-error').text($('body').data('messages').filter_failed);
  }).always(function () {
    panel.removeAttr('aria-busy');
  });
});

window.refreshFilteredIndex = function () {
  const panel = $('.filtered-index[data-url]');
  const url = panel.find('[data-refresh-url]').data('refresh-url');
  if (!url) return;
  $.getScript(url).fail(() => panel.find('.filter-error').text($('body').data('messages').refresh_failed));
};

// Row changes can affect filtering, sort position and the last page.
$(document).on('ajaxSuccess', function (_, xhr, request) {
  const list = $('.filtered-index[data-url]').data('url');
  if (!list || !$('#filtered-count').length) return;
  const path = new URL(request.url, window.location.href).pathname;
  const related = (list === '/clients' && path.startsWith('/client_cards')) ||
    (list === '/financial_operations' && path.startsWith('/financial_operation_payments')) ||
    (list === '/orders' && path.endsWith('/move_order_estimated_date'));
  if (!related && path !== list && !path.startsWith(list + '/')) return;
  if (path.endsWith('/filter')) return;
  if (request.type === 'GET' && !/\/(in_work|confirm_measurement|confirm_calculation|set_main)$/.test(path)) return;
  window.refreshFilteredIndex();
});
