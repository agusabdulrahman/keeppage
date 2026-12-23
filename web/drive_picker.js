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

  // ---------------------------------------------------------------- PWA
  // An installed PWA has no Back button: the Picker's Google cookie prompt
  // would strand the user, so the app opens the Picker in a browser tab.
  window.pustakaIsStandalone = function () {
    return (
      window.matchMedia('(display-mode: standalone)').matches ||
      window.navigator.standalone === true
    );
  };

  // iPhone/iPad (iPadOS reports itself as a Mac with touch). Every browser
  // there is WebKit, which blocks the Picker's Google cookies by default.
  window.pustakaIsIos = function () {
    return (
      /iPad|iPhone|iPod/.test(navigator.userAgent) ||
      (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)
    );
  };

  window.pustakaCloseTab = function () {
    window.close();
  };

  // ------------------------------------------------ Upload from the device
  // Step 1 runs inside the tap (browsers only open file dialogs on a user
  // gesture); step 2 uploads after the app has fetched a Drive token.
  let chosenFiles = [];

  window.pustakaChooseLocalFiles = function () {
    return new Promise(function (resolve) {
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = '.pdf,.epub,application/pdf,application/epub+zip';
      input.multiple = true;
      input.style.display = 'none';
      document.body.appendChild(input);
      let done = false;
      function finish(files) {
        if (done) return;
        done = true;
        chosenFiles = files;
        input.remove();
        resolve(files.length);
      }
      input.addEventListener('change', function () {
        finish(Array.from(input.files || []));
      });
      input.addEventListener('cancel', function () {
        finish([]);
      });
      input.click();
    });
  };

  const DRIVE = 'https://www.googleapis.com/drive/v3/files';
  const UPLOAD = 'https://www.googleapis.com/upload/drive/v3/files';
  const FOLDER_MIME = 'application/vnd.google-apps.folder';

  async function driveFetch(url, token, init) {
    const res = await fetch(url, Object.assign({}, init, {
      headers: Object.assign(
        { Authorization: 'Bearer ' + token },
        (init && init.headers) || {}
      ),
    }));
    if (res.status === 401 || res.status === 403) {
      throw new Error('auth:' + res.status);
    }
    if (!res.ok) throw new Error('drive:' + res.status);
    return res;
  }

  // The "Keeppage" folder made by this app (drive.file only sees
  // files and folders the app created or the user picked).
  async function appFolder(token) {
    const q = encodeURIComponent(
      "name = 'Keeppage' and mimeType = '" + FOLDER_MIME +
      "' and trashed = false"
    );
    const found = await (await driveFetch(
      DRIVE + '?q=' + q + '&fields=files(id)&spaces=drive', token
    )).json();
    if (found.files && found.files.length) return found.files[0].id;
    const made = await (await driveFetch(DRIVE + '?fields=id', token, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ name: 'Keeppage', mimeType: FOLDER_MIME }),
    })).json();
    return made.id;
  }

  function mimeOf(file) {
    if (file.type) return file.type;
    return /\.epub$/i.test(file.name) ? 'application/epub+zip' : 'application/pdf';
  }

  // Resumable upload: works for any size (multipart is meant for <= 5 MB).
  async function uploadOne(file, folderId, token) {
    const mimeType = mimeOf(file);
    const start = await driveFetch(
      UPLOAD + '?uploadType=resumable&fields=id,name,mimeType,size', token, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'X-Upload-Content-Type': mimeType,
          'X-Upload-Content-Length': String(file.size),
        },
        body: JSON.stringify({ name: file.name, mimeType: mimeType, parents: [folderId] }),
      }
    );
    const session = start.headers.get('Location');
    if (!session) throw new Error('drive:no-upload-session');
    const res = await fetch(session, {
      method: 'PUT',
      headers: { 'Content-Type': mimeType },
      body: file,
    });
    if (!res.ok) throw new Error('drive:' + res.status);
    const f = await res.json();
    return {
      id: f.id,
      name: f.name,
      mimeType: f.mimeType,
      sizeBytes: f.size != null ? Number(f.size) : file.size,
    };
  }

  // Returns the same JSON shape as pustakaPickFiles.
  window.pustakaUploadChosen = async function (token) {
    const files = chosenFiles;
    chosenFiles = [];
    if (!files.length) return '[]';
    const folderId = await appFolder(token);
    const out = [];
    for (const file of files) {
      out.push(await uploadOne(file, folderId, token));
    }
    return JSON.stringify(out);
  };

  // ------------------------------------------------------------- Picker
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
