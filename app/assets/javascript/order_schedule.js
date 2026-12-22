$(document).on('shown.modal', '#move-order-estimated-date-modal', function () {
  const modal = $(this);
  const messages = $('body').data('messages');
  const calendar = modal.find('#schedule-calendar');
  const preview = modal.find('#schedule-preview');
  const error = modal.find('#schedule-error');
  modal.find('.close').focus();
  if (!calendar.length) return;

  const { otherLoad, orderLoad, capacity, today, url } = calendar.data();
  let pending = false;
  function showPreview(params) {
    if (pending) return;
    pending = true;
    calendar.attr('aria-busy', 'true');
    modal.find('#schedule-auto').prop('disabled', true);
    // error.text(messages.loading);
    $.get(url, params, null, 'html').done(function (html) {
      modal.addClass('is-preview');
      $(document).trigger('tooltip:hide');
      calendar.hide();
      error.empty();
      preview.html(html).find('.schedule-choice').focus();
    }).fail(function (xhr) {
      error.text(xhr.status === 422 ? xhr.responseText : messages.preview_failed);
    }).always(function () {
      pending = false;
      calendar.removeAttr('aria-busy');
      modal.find('#schedule-auto').prop('disabled', false);
    });
  }

  modal.find('#schedule-auto').on('click', () => showPreview({ automatic: 1 }));
  if (!window.flatpickr) {
    error.text(messages.calendar_failed);
    return;
  }
  function enableKeyboard() {
    calendar.find('.flatpickr-day:not(.flatpickr-disabled)').first().attr('tabindex', 0);
  }
  const picker = flatpickr(calendar.find('input')[0], {
    inline: true,
    disableMobile: true,
    locale: flatpickr.l10ns.ru,
    minDate: today,
    dateFormat: 'Y-m-d',
    ariaDateFormat: 'd.m.Y',
    onReady: enableKeyboard,
    onMonthChange: enableKeyboard,
    onYearChange: enableKeyboard,
    // The calendar shows all bookings. Only other orders can block a move.
    disable: [date => otherLoad[flatpickr.formatDate(date, 'Y-m-d')] >= capacity],
    onDayCreate(_, value, instance, day) {
      // Flatpickr fills incomplete weeks with dates from the adjacent months.
      if (day.classList.contains('prevMonthDay') || day.classList.contains('nextMonthDay')) {
        day.classList.add('hidden', 'flatpickr-disabled');
        day.setAttribute('aria-hidden', 'true');
        return;
      }

      const key = instance.formatDate(day.dateObj, 'Y-m-d');
      day.dataset.date = key;
      const own = orderLoad[key] || 0;
      const used = (otherLoad[key] || 0) + own;
      if (day.classList.contains('flatpickr-disabled')) day.setAttribute('aria-disabled', 'true');
      if (!used) return;

      day.classList.add(used >= capacity ? 'full' : 'partial');
      if (own) day.classList.add('current-order');
      const tooltip = (own ? messages.load_with_order : messages.load)
        .replace('%{used}', used / 100)
        .replace('%{capacity}', capacity / 100)
        .replace('%{own}', own / 100);
      day.dataset.tooltip = tooltip;
      day.setAttribute('aria-label', day.getAttribute('aria-label') + ', ' + tooltip);
    },
    onChange(_, date) {
      if (date) showPreview({ start_date: date });
    }
  });
  const firstBooking = Object.keys(orderLoad).sort().find(date => date >= today);
  if (firstBooking) {
    picker.jumpToDate(firstBooking);
    enableKeyboard();
  }

  modal.on('click', '#schedule-back', function () {
    const selected = picker.input.value;
    modal.removeClass('is-preview');
    preview.empty();
    error.empty();
    calendar.show();
    picker.clear(false, false);
    enableKeyboard();
    if (selected) {
      calendar.find(`.flatpickr-day[data-date="${selected}"]`).focus();
    } else {
      modal.find('#schedule-auto').focus();
    }
  });
  preview.on('ajax:error', () => error.text(messages.save_failed));
});
