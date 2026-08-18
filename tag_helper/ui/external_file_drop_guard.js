function isExternalFileDrag(event) {
  const dataTransfer = event?.dataTransfer;
  if (!dataTransfer) return false;

  if (dataTransfer.files?.length > 0) return true;

  return Array.from(dataTransfer.types || []).includes("Files");
}

function preventExternalFileNavigation(event) {
  if (!isExternalFileDrag(event)) return;

  event.preventDefault();

  if (event.type === "dragover" && event.dataTransfer) {
    event.dataTransfer.dropEffect = "none";
  }
}

function preventContextMenu(event) {
  event.preventDefault();
}

function restrictElementDrag(event) {
  const target = event.target instanceof Element ? event.target : null;
  const allowed = target?.closest("[data-allow-drag='true']");
  const text = allowed?.textContent?.trim() || "";
  if (!allowed || !text) {
    event.preventDefault();
    return;
  }

  if (event.dataTransfer) {
    event.dataTransfer.effectAllowed = "copy";
    event.dataTransfer.setData("text/plain", text);
  }
}

function initExternalFileDropGuard() {
  window.addEventListener(
    "contextmenu",
    preventContextMenu,
    true
  );

  window.addEventListener(
    "dragstart",
    restrictElementDrag,
    true
  );

  window.addEventListener(
    "dragover",
    preventExternalFileNavigation,
    true
  );

  window.addEventListener(
    "drop",
    preventExternalFileNavigation,
    true
  );
}
