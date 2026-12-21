// Google Drive Picker bridge for the Flutter web app.
// Dart calls window.pustakaPickFiles(token, apiKey, appId) and gets back a
// JSON string: [{ id, name, mimeType, sizeBytes }] ("[]" when cancelled).
// The picked files are granted to the app under the drive.file scope.
(function () {
  let pickerLoaded = null;

  function loadPicker() {
    if (pickerLoaded) return pickerLoaded;
    pickerLoaded = new Promise(function (resolve, reject) {
      const script = document.createElement('script');
      script.src = 'https://apis.google.com/js/api.js';
      script.onload = function () {
        gapi.load('picker', { callback: resolve, onerror: reject });
      };
      script.onerror = function () {
        pickerLoaded = null;
        reject(new Error('Gagal memuat Google Picker'));
      };
      document.head.appendChild(script);
    });
    return pickerLoaded;
  }

  window.pustakaPickFiles = async function (token, apiKey, appId) {
    await loadPicker();
    const p = google.picker;
    return new Promise(function (resolve) {
      const ebooks = new p.DocsView(p.ViewId.DOCS)
        .setMimeTypes('application/pdf,application/epub+zip')
        .setIncludeFolders(true)
        .setSelectFolderEnabled(false);
      const upload = new p.DocsUploadView().setIncludeFolders(true);

      const picker = new p.PickerBuilder()
        .setOAuthToken(token)
        .setDeveloperKey(apiKey)
        .setAppId(appId)
        .setTitle('Pilih ebook (PDF / EPUB)')
        .addView(ebooks)
        .addView(upload)
        .enableFeature(p.Feature.MULTISELECT_ENABLED)
        .setCallback(function (data) {
          const action = data[p.Response.ACTION];
          if (action === p.Action.PICKED) {
            const docs = data[p.Response.DOCUMENTS].map(function (d) {
              return {
                id: d[p.Document.ID],
                name: d[p.Document.NAME],
                mimeType: d[p.Document.MIME_TYPE],
                sizeBytes: d.sizeBytes != null ? Number(d.sizeBytes) : null,
              };
            });
            resolve(JSON.stringify(docs));
          } else if (action === p.Action.CANCEL) {
            resolve('[]');
          }
        })
        .build();
      picker.setVisible(true);
    });
  };
})();
