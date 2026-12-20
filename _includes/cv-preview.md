```{=html}
<script>
(() => {
  // Keep both links available even when the browser cannot display PDFs inline.
  if (navigator.pdfViewerEnabled === false) return;
  const page = document.querySelector(".cv-intro");
  const desktop = window.matchMedia("(min-width: 992px)");
  const preview = document.createElement("iframe");
  preview.title = page.dataset.previewTitle;
  preview.src = page.querySelector("a[download]").href;

  function updatePreview() {
    if (desktop.matches && !preview.isConnected) page.append(preview);
    if (!desktop.matches) preview.remove();
  }

  // Let the page settle before the browser sizes its PDF viewer.
  document.fonts.ready.then(() => requestAnimationFrame(updatePreview));
  desktop.addEventListener("change", updatePreview);
})();
</script>
```
