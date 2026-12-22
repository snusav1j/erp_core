$(document).on('click', 'a[data-preview-url]', function (event) {
  const dialog = document.getElementById('attachment-preview');
  const pdf = this.dataset.mime === 'application/pdf';
  if (!dialog?.showModal || (pdf && navigator.pdfViewerEnabled === false)) return;
  event.preventDefault();
  const body = dialog.querySelector('.modal-body');
  const title = this.textContent.trim();
  const file = document.createElement(pdf ? 'iframe' : 'img');
  dialog.querySelector('h4').textContent = title;
  dialog.querySelector('a').href = this.href;
  file.title = title;
  if (!pdf) file.alt = title;
  file.onerror = () => { body.textContent = body.dataset.error; };
  file.src = this.dataset.previewUrl;
  body.replaceChildren(file);
  dialog.onclose = () => body.replaceChildren();
  dialog.showModal();
});

$(document).on('click', '#attachment-preview button', function () {
  this.closest('dialog').close();
});
