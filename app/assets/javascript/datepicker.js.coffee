jQuery.fn.datePicker = ->

  this.each ->
    return if this._flatpickr or !window.flatpickr

    flatpickr(this,
      locale: flatpickr.l10ns.ru
      disableMobile: true
      altInput: true
      altFormat: 'd.m.Y'
      onReady: (_, value, picker) ->
        label = picker.input.labels?[0] or document.querySelector("label[for='#{picker.input.id}']")
        picker.altInput.setAttribute('aria-label', label.textContent.trim()) if label
      dateFormat: 'Y-m-d'
      allowInput: true
    )

  this

jQuery.fn.datetimePicker = ->

  this.each ->
    return if this._flatpickr or !window.flatpickr

    flatpickr(this,
      locale: flatpickr.l10ns.ru
      disableMobile: true
      enableTime: true
      dateFormat: 'Y-m-d H:i'
      allowInput: true
    )

  this

jQuery.fn.datetimePickerLimits = (options) ->

  this.each ->
    return if this._flatpickr or !window.flatpickr

    flatpickr(this,
      locale: flatpickr.l10ns.ru
      disableMobile: true
      enableTime: true
      dateFormat: 'Y-m-d H:i'
      allowInput: true
      plugins: [
        new minMaxTimePlugin(
          table: options.table
        )
      ]
    )

  this

$(document).ready ->
  $('input[type=date], .datepicker').datePicker()
  $('.datetime-picker').datetimePicker()

$(document).on 'shown.modal', '.modal', ->
  $(this).find('input[type=date], .datepicker').datePicker()

$(document).on 'hidden.modal', '.modal', ->
  $(this).find('input.flatpickr-input').each ->
    this._flatpickr?.destroy()
