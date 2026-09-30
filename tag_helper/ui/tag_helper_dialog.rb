# encoding: UTF-8

require_relative 'settings_dialog'

module TagApplier
  module UI
    class TagHelperDialog
      WIDTH = 720
      INITIAL_HEIGHT = 560
      MIN_HEIGHT = 480
      TITLE_BAR_FALLBACK = 32

      def initialize(app)
        @app = app
      end

      def show
        @dialog = nil unless dialog_visible?
        dialog.show
        schedule_payload(@app.apply_payload)
      end

      def show_with_payload(payload)
        @dialog = nil unless dialog_visible?
        dialog.show
        schedule_payload(payload)
      end

      def refresh(payload = @app.apply_payload)
        return unless @dialog

        push_payload(payload)
      end

      def close
        @dialog.close if dialog_visible?
        @dialog = nil
      end

      private

      def dialog
        @dialog ||= begin
          dlg = ::UI::HtmlDialog.new(
            dialog_title: 'SeoulSpace Tag Helper',
            preferences_key: 'TagApplier.ApplyDialog',
            scrollable: false,
            resizable: false,
            width: WIDTH,
            height: INITIAL_HEIGHT,
            style: ::UI::HtmlDialog::STYLE_UTILITY
          )
          dlg.set_html(html)
          register_callbacks(dlg)
          dlg
        end
      end

      def register_callbacks(dlg)
        dlg.add_action_callback('ready') { schedule_payload(@app.apply_payload) }
        dlg.add_action_callback('optionsChanged') do |_context, json|
          push_options(@app.options_for(JSON.parse(json)))
        end
        dlg.add_action_callback('applyTag') do |_context, json|
          result = @app.apply_from_ui(JSON.parse(json))
          execute("window.TagApplier.applyResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('setOutlinerAutoOrganize') do |_context, value|
          @app.set_outliner_auto_organize(value)
        end
        dlg.add_action_callback('setDivision') do |_context, json|
          result = @app.set_division(JSON.parse(json))
          execute("window.TagApplier.divisionResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('settingsReady') do
          execute("window.TagApplier.settingsInit(#{JSON.generate(@app.settings_payload)})")
        end
        dlg.add_action_callback('saveSettings') do |_context, json|
          result = @app.save_settings(JSON.parse(json))
          execute("window.TagApplier.settingsSaveResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('normalizeExistingTags') do
          result = @app.normalize_existing_tags
          execute("window.TagApplier.settingsNormalizeResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('organizeTagFolders') do
          result = @app.organize_all_tag_folders
          execute("window.TagApplier.settingsOrganizeFoldersResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('saveUserCategory') do |_context, json|
          result = @app.save_user_category(JSON.parse(json))
          execute("window.TagApplier.settingsCatalogResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('deleteUserCategory') do |_context, json|
          result = @app.delete_user_category(JSON.parse(json))
          execute("window.TagApplier.settingsCatalogResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('previewCatalogImport') do |_context, json|
          result = @app.preview_catalog_import(JSON.parse(json))
          execute("window.TagApplier.settingsImportPreviewResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('applyCatalogImport') do |_context, json|
          result = @app.apply_catalog_import(JSON.parse(json))
          execute("window.TagApplier.settingsImportApplyResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('saveCatalogWorkbook') do |_context, json|
          result = @app.save_catalog_workbook(JSON.parse(json))
          execute("window.TagApplier.settingsWorkbookSaveResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('resizeDialog') do |_context, content_height, chrome_height|
          content = [content_height.to_i, 0].max
          chrome = chrome_height.to_i
          chrome = TITLE_BAR_FALLBACK unless chrome.positive?
          dlg.set_size(WIDTH, [content + chrome, MIN_HEIGHT].max)
        end
      end

      def push_payload(payload)
        execute("window.TagApplier.init(#{JSON.generate(payload)})")
      end

      def push_options(payload)
        execute("window.TagApplier.updateOptions(#{JSON.generate(payload)})")
      end

      def execute(script)
        @dialog.execute_script(script) if @dialog
      end

      def dialog_visible?
        @dialog && @dialog.visible?
      rescue StandardError
        false
      end

      def schedule_payload(payload)
        push_payload(payload)
        return unless defined?(::UI) && ::UI.respond_to?(:start_timer)

        ::UI.start_timer(0.1, false) { push_payload(payload) }
      end

      def html
        <<~HTML
          <!doctype html>
          <html lang="ko">
          <head>
            <meta charset="utf-8">
            <style>
:root {
  color-scheme: dark;
  --border: #373633;
  --border-focus: #8ab4f8;
  --text: #d8d6d0;
  --muted: #85827b;
  --primary: #8ab4f8;
  --primary-dark: #6f9fe8;
  --primary-light: rgba(138, 180, 248, 0.12);
  --surface: #1c1c1b;
  --surface-card: #242422;
  --accent: #f0c36a;
  --success: #3ebc71;
  --danger-bg: rgba(249, 112, 102, 0.10);
  --danger-text: #f97066;
  --radius: 6px;
}
body.theme-dark {
  color-scheme: dark;
  --border: #373633;
  --border-focus: #8ab4f8;
  --text: #d8d6d0;
  --muted: #85827b;
  --primary: #8ab4f8;
  --primary-dark: #6f9fe8;
  --primary-light: rgba(138, 180, 248, 0.12);
  --surface: #1c1c1b;
  --surface-card: #242422;
  --accent: #f0c36a;
  --success: #3ebc71;
  --danger-bg: rgba(249, 112, 102, 0.10);
  --danger-text: #f97066;
}
* { box-sizing: border-box; }
body {
  margin: 0;
  padding: 14px;
  min-width: 696px;
  min-height: 0;
  overflow-x: hidden;
  overflow-y: hidden;
  font-family: "Pretendard", "Malgun Gothic", "Apple SD Gothic Neo", sans-serif;
  font-size: 13px;
  color: var(--text);
  background: var(--surface);
}

/* ── Division row ── */
.division-row {
  display: grid;
  grid-template-columns: 70px 1fr;
  align-items: center;
  gap: 10px;
  padding: 0 0 10px;
}
.division-label {
  font-weight: 600;
  font-size: 11px;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  color: var(--muted);
}
.division-value {
  min-height: 30px;
  padding: 7px 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  color: var(--text);
  font-weight: 600;
}

/* ── Toolbar ── */
.toolbar {
  display: grid;
  grid-template-columns: minmax(130px, 0.9fr) minmax(170px, 1.2fr) minmax(176px, 0.9fr) auto;
  gap: 10px;
  align-items: end;
  padding-bottom: 12px;
  border-bottom: 1px solid var(--border);
}
.control label, .panel-title {
  display: block;
  margin-bottom: 5px;
  font-weight: 600;
  font-size: 11px;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  color: var(--muted);
}
select, input {
  width: 100%;
  height: 34px;
  padding: 5px 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  color: var(--text);
  font: inherit;
  transition: border-color 0.15s;
  appearance: none;
  -webkit-appearance: none;
}
select {
  background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32' fill='none' stroke='%2364748b' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'%3E%3Cg transform='scale(1.3333333333)'%3E%3Cpolyline points='6 9 12 15 18 9'%3E%3C/polyline%3E%3C/g%3E%3C/svg%3E");
  background-repeat: no-repeat;
  background-position: right 10px center;
  background-size: 12px 12px;
  padding-right: 28px;
}
select:focus, input:focus {
  outline: none;
  border-color: var(--border-focus);
}

/* ── Floor range ── */
.floor-cell { min-width: 176px; }
.floor-range {
  display: flex;
  align-items: center;
  gap: 6px;
}
.floor-range[hidden], #singleFloorWrap[hidden] { display: none; }
.floor-range select { min-width: 72px; }
.separator {
  color: var(--muted);
  font-size: 16px;
  line-height: 1;
  flex-shrink: 0;
}

/* ── Content area ── */
.content {
  display: grid;
  grid-template-columns: minmax(260px, 1fr) minmax(260px, 1fr);
  gap: 12px;
  margin-top: 12px;
  height: 236px;
  min-height: 0;
}
.panel {
  min-width: 0;
  min-height: 0;
}

/* ── Minor panel (left) ── */
.minor-panel {
  display: flex;
  flex-direction: column;
  height: 100%;
  min-height: 0;
  overflow: hidden;
}
.minor-list {
  flex: 1 1 0;
  height: 0;
  min-height: 0;
  overflow-x: hidden;
  overflow-y: auto;
  scrollbar-gutter: stable;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  padding: 6px;
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  grid-auto-rows: 31px;
  align-content: flex-start;
  gap: 5px;
}
.minor-list::-webkit-scrollbar {
  width: 10px;
}
.minor-list::-webkit-scrollbar-track {
  background: var(--surface);
  border-radius: 999px;
}
.minor-list::-webkit-scrollbar-thumb {
  background: #cbd5e1;
  border: 2px solid var(--surface);
  border-radius: 999px;
}
.minor-list::-webkit-scrollbar-thumb:hover {
  background: #94a3b8;
}
.theme-dark .minor-list::-webkit-scrollbar-thumb {
  background: #484f58;
}
.theme-dark .minor-list::-webkit-scrollbar-thumb:hover {
  background: #6e7681;
}
.minor-item {
  position: relative;
  width: 100%;
  height: 31px;
  min-width: 0;
  padding: 0 32px 0 10px;
  border: 1px solid var(--border);
  border-radius: 6px;
  background: var(--surface-card);
  color: var(--text);
  font: inherit;
  font-size: 12px;
  cursor: pointer;
  overflow: hidden;
  text-align: left;
  text-overflow: ellipsis;
  transition: border-color 0.12s, background 0.12s, color 0.12s;
  white-space: nowrap;
}
.minor-item:hover {
  background: var(--primary-light);
  border-color: var(--primary);
  color: var(--primary);
}
.minor-item.selected {
  border-color: var(--primary);
  color: var(--primary);
  background: var(--primary-light);
  font-weight: 600;
  border-left-width: 4px;
  padding-left: 7px;
}
.minor-item.selected::after {
  position: absolute;
  top: 50%;
  right: 8px;
  display: grid;
  place-items: center;
  width: 16px;
  height: 16px;
  border-radius: 50%;
  background: var(--primary);
  color: #fff;
  content: "✓";
  font-size: 10px;
  font-weight: 800;
  line-height: 1;
  transform: translateY(-50%);
}
.minor-item:focus-visible {
  outline: 2px solid var(--primary);
  outline-offset: 1px;
}
.minor-empty {
  grid-column: 1 / -1;
  align-self: center;
  color: var(--muted);
  font-size: 12px;
  text-align: center;
}

/* ── Search ── */
.panel-search {
  margin-bottom: 8px;
  background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32' fill='none' stroke='%2364748b' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'%3E%3Cg transform='scale(1.3333333333)'%3E%3Ccircle cx='11' cy='11' r='8'%3E%3C/circle%3E%3Cline x1='21' y1='21' x2='16.65' y2='16.65'%3E%3C/line%3E%3C/g%3E%3C/svg%3E");
  background-repeat: no-repeat;
  background-position: 10px center;
  background-size: 13px 13px;
  padding-left: 30px !important;
}

/* ── Right panel ── */
.candidate-wrap {
  display: grid;
  gap: 8px;
  align-content: start;
}
.facility-code {
  display: grid;
  grid-template-columns: 1fr 1fr;
  align-items: end;
  gap: 8px;
}
.facility-code[hidden] { display: none; }
.facility-code .prefix {
  height: 34px;
  padding: 8px 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface);
  color: var(--muted);
  white-space: nowrap;
  font-size: 12px;
  font-family: "Consolas", "Courier New", monospace;
}
.facility-code input { text-align: center; }

/* ── Remarks ── */
.remarks {
  min-height: 44px;
  padding: 9px 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  color: #475569;
  line-height: 1.5;
  font-size: 12px;
}
.theme-dark .remarks { color: var(--text); }
.remarks:empty::before {
  content: "비고 없음";
  color: #cbd5e1;
}

/* ── Status ── */
.status {
  height: 38px;
  min-height: 38px;
  padding: 0 12px;
  border-radius: var(--radius);
  background: var(--surface-card);
  border: 1px solid var(--border);
  color: var(--muted);
  line-height: 38px;
  font-size: 12px;
}
.status.none {
  color: var(--danger-text);
  background: var(--danger-bg);
  border-color: #fecaca;
}
.status.disabled {
  color: var(--muted);
  background: var(--surface);
}

/* ── Apply button ── */
button.primary {
  min-width: 100px;
  height: 34px;
  border: 0;
  border-radius: var(--radius);
  background: var(--primary);
  color: #fff;
  font-weight: 700;
  font-size: 13px;
  cursor: pointer;
  letter-spacing: 0.02em;
  transition: background 0.15s;
}
button.primary:hover {
  background: var(--primary-dark);
}
button.primary:disabled {
  background: #cbd5e1;
  cursor: default;
}

/* ── Bottom bar ── */
.message {
  color: var(--success);
  font-size: 12px;
  font-weight: 500;
}
.message:empty { display: none; }
.bottom-bar {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(0, 1fr) 38px;
  grid-template-rows: auto 38px auto;
  gap: 8px;
  align-items: start;
  margin-top: 10px;
}
.status-label {
  color: var(--muted);
  font-size: 10px;
  font-weight: 700;
  letter-spacing: 0.04em;
  text-transform: uppercase;
}
.status-header {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  height: 18px;
  min-height: 18px;
}
.outliner-heading {
  display: inline-flex;
  align-items: flex-end;
  gap: 4px;
  min-width: 0;
}
.switch {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  color: var(--muted);
  font-size: 10px;
  font-weight: 700;
  letter-spacing: 0.02em;
  cursor: pointer;
  user-select: none;
}
.switch-label {
  color: var(--muted);
}
.switch input {
  position: absolute;
  opacity: 0;
  width: 1px;
  height: 1px;
}
.switch-track {
  position: relative;
  width: 34px;
  height: 18px;
  border-radius: 999px;
  background: #cbd5e1;
  transition: background 0.15s;
}
.switch-track::after {
  content: "";
  position: absolute;
  top: 2px;
  left: 2px;
  width: 14px;
  height: 14px;
  border-radius: 999px;
  background: #fff;
  transition: transform 0.15s;
}
.switch input:checked + .switch-track {
  background: var(--primary);
}
.switch input:checked + .switch-track::after {
  transform: translateX(16px);
}
.switch-text {
  min-width: 20px;
  text-align: left;
}
.status-value {
  height: 38px;
  min-height: 38px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.icon-button {
  width: 38px;
  height: 38px;
  grid-column: 3;
  grid-row: 2;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  color: #64748b;
  font-size: 16px;
  line-height: 1;
  cursor: pointer;
  transition: border-color 0.15s, background 0.15s, color 0.15s;
}
.message {
  grid-column: 1 / 3;
}
.theme-dark .icon-button { color: var(--muted); }
.icon-button:hover {
  background: var(--primary-light);
  border-color: var(--primary);
  color: var(--primary);
}
@media (max-width: 680px) {
  .toolbar { grid-template-columns: 1fr 1fr; }
  .content { grid-template-columns: 1fr; }
}

/* Three-step workflow */
[hidden] { display: none !important; }
body {
  padding: 12px;
  min-height: 0;
  overflow: hidden;
}
.workflow {
  display: grid;
  gap: 8px;
}
.top-settings {
  position: absolute;
  z-index: 5;
  top: 20px;
  right: 26px;
  grid-column: auto;
  grid-row: auto;
}
.classification-section .section-heading { padding-right: 44px; }
.workflow-section {
  min-width: 0;
  padding: 12px 14px;
  border: 1px solid var(--border);
  border-radius: 10px;
  background: var(--surface-card);
}
.section-heading {
  display: flex;
  align-items: center;
  gap: 9px;
  margin-bottom: 10px;
}
.section-heading.compact { margin-bottom: 8px; }
.section-heading h2 {
  margin: 0;
  font-size: 14px;
  line-height: 1.2;
}
.section-heading p {
  margin: 2px 0 0;
  color: var(--muted);
  font-size: 11px;
  line-height: 1.25;
}
.step-number {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 24px;
  height: 24px;
  flex: 0 0 24px;
  border-radius: 999px;
  background: var(--primary);
  color: #fff;
  font-size: 11px;
  font-weight: 800;
}
.classification-controls {
  display: grid;
  grid-template-columns: minmax(140px, 0.8fr) minmax(180px, 1fr) minmax(220px, 1.25fr);
  gap: 10px;
}
.minor-browser {
  display: grid;
  grid-template-columns: minmax(0, 1fr);
  grid-template-rows: 34px minmax(0, 1fr);
  gap: 8px;
  height: 188px;
  margin-top: 8px;
}
.minor-browser .panel-search {
  height: 34px;
  margin: 0;
}
.minor-list {
  display: grid;
  height: auto;
  min-height: 0;
  padding: 6px;
  align-content: flex-start;
  overflow-y: auto;
}
.attribute-controls {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(190px, 1fr));
  align-items: end;
  gap: 12px;
}
.attribute-empty {
  padding: 8px 10px;
  border-radius: var(--radius);
  background: var(--surface);
  color: var(--muted);
  font-size: 12px;
}
.floor-cell { min-width: 0; }
.floor-range { gap: 8px; }
.floor-range select { min-width: 0; }
.facility-code {
  display: block;
}
.facility-input {
  display: grid;
  grid-template-columns: minmax(70px, auto) 80px;
  gap: 6px;
}
.facility-code .prefix {
  height: 34px;
  padding: 8px 10px;
}
.remarks-wrap { min-width: 0; }
.remarks {
  min-height: 34px;
  height: auto;
  padding: 7px 9px;
  overflow-wrap: anywhere;
  white-space: normal;
}
.candidate-control {
  display: grid;
  grid-template-columns: 100px minmax(0, 1fr);
  align-items: center;
  gap: 8px;
  margin-bottom: 8px;
}
.candidate-control .panel-title { margin: 0; }
.preview-grid {
  display: grid;
  grid-template-columns: minmax(0, 0.9fr) minmax(0, 1.35fr);
  gap: 10px;
}
.preview-block { min-width: 0; }
.status-header { margin-bottom: 4px; }
.status-header .status-label { margin-bottom: 0; }
.status {
  height: 40px;
  min-height: 40px;
  padding: 0 12px;
  line-height: 40px;
}
#status {
  color: var(--text);
  background: var(--primary-light);
  border-color: var(--border-focus);
  font-family: "Consolas", "Courier New", monospace;
  font-size: 13px;
  font-weight: 700;
  cursor: grab;
  user-select: text;
  -webkit-user-drag: element;
}
#status:active {
  cursor: grabbing;
}
#status.none {
  color: var(--danger-text);
  background: var(--danger-bg);
  border-color: #fecaca;
}
#outlinerStatus.outliner-disabled {
  color: var(--muted);
  background: transparent;
  border-color: transparent;
  font-style: italic;
}
#outlinerStatus {
  height: auto;
  min-height: 40px;
  max-height: 124px;
  padding: 8px 12px;
  overflow-x: hidden;
  overflow-y: auto;
  scrollbar-gutter: stable;
  line-height: 1.45;
  white-space: normal;
}
.outliner-refresh {
  width: 16px;
  height: 16px;
  min-width: 0;
  padding: 0;
  border: 1px solid var(--border);
  border-radius: 3px;
  background: var(--surface-card);
  color: var(--muted);
  font-size: 12px;
  line-height: 1;
  cursor: pointer;
}
.outliner-refresh:hover {
  border-color: var(--primary);
  background: var(--primary-light);
  color: var(--primary);
}
.outliner-tree {
  display: grid;
  gap: 0;
  font-size: 12px;
}
.outliner-tree-node {
  display: flex;
  align-items: center;
  min-width: 0;
  min-height: 19px;
  padding-top: 0;
  padding-right: 6px;
  padding-bottom: 0;
  line-height: 19px;
}
.outliner-tree-node:nth-child(even) {
  background: rgba(100, 116, 139, 0.025);
}
.theme-dark .outliner-tree-node:nth-child(even) {
  background: rgba(255, 255, 255, 0.018);
}
.outliner-tree-branch {
  position: relative;
  width: 18px;
  height: 19px;
  flex: 0 0 18px;
  color: var(--muted);
}
.outliner-tree-branch::before,
.outliner-tree-branch::after {
  position: absolute;
  content: "";
  pointer-events: none;
}
.outliner-tree-branch::before {
  top: 0;
  bottom: 9px;
  left: 5px;
  border-left: 1px solid currentColor;
}
.outliner-tree-branch.has-previous::before {
  top: -10px;
}
.outliner-tree-branch.has-next::before {
  bottom: -10px;
}
.outliner-tree-branch::after {
  top: 9px;
  left: 5px;
  width: 9px;
  border-top: 1px solid currentColor;
}
.outliner-tree-node:first-child .outliner-tree-branch { display: none; }
.outliner-tree-icon {
  margin-right: 6px;
  color: var(--text);
  font-size: 9px;
}
.outliner-tree-label {
  min-width: 0;
  overflow-wrap: anywhere;
}
.outliner-tree-solid {
  flex: 0 0 auto;
  margin-left: 4px;
  color: var(--muted);
  font-size: 10px;
  opacity: 0.72;
}
.outliner-tree-tag {
  flex: 0 0 auto;
  margin-left: auto;
  padding: 1px 5px;
  border-radius: 3px;
  background: #64748b;
  color: #fff;
  font-family: "Consolas", "Courier New", monospace;
  font-size: 10px;
  line-height: 16px;
  white-space: nowrap;
  opacity: 0.85;
}
.result-actions {
  display: grid;
  grid-template-columns: minmax(0, 1fr) auto;
  align-items: center;
  gap: 8px;
  margin-top: 9px;
}
.result-actions .icon-button {
  grid-column: auto;
  grid-row: auto;
}
.result-actions .message { grid-column: auto; }
button.primary {
  min-width: 112px;
  height: 38px;
}
@media (max-width: 760px) {
  .classification-controls { grid-template-columns: 1fr 1fr 1fr; }
  .minor-browser { grid-template-columns: minmax(0, 1fr); }
  .attribute-controls { grid-template-columns: repeat(auto-fit, minmax(190px, 1fr)); }
}
.settings-modal-backdrop {
  position: fixed;
  z-index: 30;
  inset: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 16px;
  background: rgba(15, 23, 42, 0.62);
}
.settings-modal {
  display: flex;
  flex-direction: column;
  width: min(720px, 100%);
  height: auto;
  min-height: 240px;
  max-height: calc(100vh - 32px);
  overflow: hidden;
  border: 1px solid var(--border);
  border-radius: 10px;
  background: var(--surface-card);
}
.settings-modal-header {
  display: grid;
  grid-template-columns: 30px minmax(0, 1fr);
  align-items: center;
  gap: 10px;
  padding: 14px 18px;
  border-bottom: 1px solid var(--border);
}
.settings-modal-back {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 30px;
  height: 30px;
  padding: 0;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  color: var(--muted);
  background: transparent;
  cursor: pointer;
}
.settings-modal-back::before {
  width: 7px;
  height: 7px;
  border-bottom: 1.5px solid currentColor;
  border-left: 1.5px solid currentColor;
  content: "";
  transform: rotate(45deg);
}
.settings-modal-back:hover {
  color: var(--primary);
  background: var(--surface);
}
.settings-modal-header h2 {
  grid-column: 2;
  margin: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 19px;
  letter-spacing: -0.01em;
}
.settings-frame {
  width: 100%;
  min-height: 0;
  flex: 1 1 auto;
  border: 0;
  background: var(--surface);
}
.settings-modal-footer {
  display: flex;
  justify-content: flex-end;
  gap: 8px;
  padding: 10px 18px;
  border-top: 1px solid var(--border);
  background: var(--surface-card);
}
.settings-modal-footer button {
  min-width: 84px;
  height: 34px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  color: var(--text);
  background: var(--surface);
  cursor: pointer;
  font-weight: 700;
}
.settings-modal-footer button:hover {
  border-color: var(--primary);
  color: var(--primary);
}
.settings-modal-footer .save-button {
  border-color: var(--primary);
  color: #fff;
  background: var(--primary);
}
.settings-modal-footer .save-button:hover {
  color: #fff;
  background: var(--primary-dark);
}
body.modal-open > .workflow,
body.modal-open > .top-settings {
  pointer-events: none;
  user-select: none;
}

              </style>
          </head>
          <body>
            <button id="settings" class="icon-button top-settings" type="button" title="설정" aria-label="설정">⚙</button>
            <main class="workflow">
              <section class="workflow-section classification-section">
                <div class="section-heading">
                  <span class="step-number">1</span>
                  <div><h2>분류</h2><p>대상에 맞는 구분, 대분류, 중분류를 선택하세요.</p></div>
                </div>
                <div class="classification-controls">
                  <div class="control">
                    <label for="division">구분</label>
                    <select id="division"></select>
                  </div>
                  <div class="control">
                    <label for="majorCategory">대분류</label>
                    <select id="majorCategory"></select>
                  </div>
                  <div class="control">
                    <label for="minorCategory">중분류</label>
                    <select id="minorCategory"></select>
                  </div>
                </div>
                <div class="minor-browser">
                  <input id="minorSearch" class="panel-search" type="search" autocomplete="off" placeholder="중분류 검색">
                  <div id="minorList" class="minor-list" aria-label="중분류 선택 목록"></div>
                </div>
              </section>

              <section class="workflow-section attributes-section">
                <div class="section-heading compact">
                  <span class="step-number">2</span>
                  <div><h2>추가 속성</h2><p>선택한 분류에 필요한 항목만 표시됩니다.</p></div>
                </div>
                <div id="attributeEmpty" class="attribute-empty">추가로 지정할 속성이 없습니다.</div>
                <div id="attributeControls" class="attribute-controls">
                  <div id="floorControl" class="control floor-cell" hidden>
                    <label id="floorLabel">층</label>
                    <div id="singleFloorWrap"><select id="floor" aria-label="층"></select></div>
                    <div id="rangeFloorWrap" class="floor-range" hidden>
                      <select id="fromFloor" aria-label="시작 층"></select>
                      <span class="separator" aria-hidden="true">→</span>
                      <select id="toFloor" aria-label="종료 층"></select>
                    </div>
                  </div>
                  <div id="facilityCodeWrap" class="facility-code" hidden>
                    <label class="panel-title" for="facilityCodeSuffix">시설구분 번호</label>
                    <div class="facility-input">
                      <div id="facilityCodePrefix" class="prefix">RM_</div>
                      <input id="facilityCodeSuffix" type="number" min="0" max="99" step="1" aria-label="시설구분 번호">
                    </div>
                  </div>
                  <div id="remarksWrap" class="remarks-wrap" hidden>
                    <div class="panel-title">참고</div>
                    <div id="remarks" class="remarks"></div>
                  </div>
                </div>
              </section>

              <section class="workflow-section result-section">
                <div class="section-heading compact">
                  <span class="step-number">3</span>
                  <div><h2>결과</h2><p>생성될 TAG와 Outliner 경로를 확인하세요.</p></div>
                </div>
                <div id="candidateControl" class="candidate-control" hidden>
                  <label class="panel-title" for="candidate">Tag 선택</label>
                  <select id="candidate"></select>
                </div>
                <div class="preview-grid">
                  <div class="preview-block">
                    <div class="status-header">
                      <div class="status-label">Tag Preview</div>
                    </div>
                    <div id="status" class="status status-value" draggable="true" data-allow-drag="true" title="TAG를 드래그하여 복사"></div>
                  </div>
                  <div class="preview-block">
                    <div class="status-header">
                      <div class="outliner-heading">
                        <div class="status-label">OUTLINER Preview</div>
                        <button id="refreshSelection" class="outliner-refresh" type="button" title="현재 Selection으로 새로고침" aria-label="현재 Selection으로 새로고침">↻</button>
                      </div>
                      <label class="switch" title="Outliner 자동 정리">
                        <span class="switch-label">자동 정리</span>
                        <input id="outlinerAutoOrganize" type="checkbox">
                        <span class="switch-track"></span>
                        <span id="outlinerAutoText" class="switch-text">ON</span>
                      </label>
                    </div>
                    <div id="outlinerStatus" class="status status-value"></div>
                  </div>
                </div>
                <div class="result-actions">
                  <div id="message" class="message"></div>
                  <button id="apply" class="primary" type="button">Tag 적용</button>
                </div>
              </section>
            </main>

            <div id="settingsModal" class="settings-modal-backdrop" role="presentation" hidden>
              <section id="settingsModalPanel" class="settings-modal" data-page="home" role="dialog" aria-modal="true" aria-labelledby="settingsModalTitle">
                <div class="settings-modal-header">
                  <button id="settingsModalBack" class="settings-modal-back" type="button" aria-label="설정 메뉴로 돌아가기" hidden></button>
                  <h2 id="settingsModalTitle">SeoulSpace Tag Helper 설정</h2>
                </div>
                <iframe id="settingsFrame" class="settings-frame" title="SeoulSpace Tag Helper 설정"></iframe>
                <div class="settings-modal-footer">
                  <button id="settingsModalSave" class="save-button" type="button">저장</button>
                  <button id="settingsModalDone" type="button">닫기</button>
                </div>
              </section>
            </div>

            <script>
              #{File.read(File.join(__dir__, 'external_file_drop_guard.js'), encoding: 'UTF-8')}

              initExternalFileDropGuard();

              window.TagApplier = (() => {
                const state = {};
                let payload = null;
                let minorCategories = [];
                let resolutionStatus = "none";
                let resolutionMessage = "";
                let pendingSettingsPayload = null;
                let activeSettingsPage = null;
                const settingsDocument = #{JSON.generate(SettingsDialog.embedded_html).gsub('<', '\\u003c')};
                const koreanCollator = new Intl.Collator("ko-KR", { sensitivity: "base", numeric: true });

                const el = (id) => document.getElementById(id);

                function optionValue(value) {
                  return value && typeof value === "object" ? String(value.value || value.code || "") : String(value);
                }

                function optionLabel(value) {
                  return value && typeof value === "object" ? String(value.label || value.name || value.code || "") : String(value);
                }

                function optionValues(values) {
                  return values.map(optionValue);
                }

                function sortMinorOptions(values) {
                  return Array.from(values || []).sort((left, right) => {
                    const leftLabel = optionLabel(left);
                    const rightLabel = optionLabel(right);
                    const leftIsSpace = leftLabel.includes("(공간)");
                    const rightIsSpace = rightLabel.includes("(공간)");
                    if (leftIsSpace !== rightIsSpace) return leftIsSpace ? -1 : 1;
                    return koreanCollator.compare(leftLabel, rightLabel);
                  });
                }

                function setOptions(select, values, selected) {
                  select.innerHTML = "";
                  values.forEach((value) => {
                    const option = document.createElement("option");
                    option.value = optionValue(value);
                    option.textContent = optionLabel(value);
                    option.selected = option.value === selected;
                    select.appendChild(option);
                  });
                  const valuesOnly = optionValues(values);
                  if (!valuesOnly.includes(select.value) && values.length > 0) {
                    select.value = valuesOnly[0];
                  }
                  return select.value;
                }

                function readState() {
                  const nextState = {
                    major_code: "",
                    major_category: el("majorCategory").value,
                    minor_category: el("minorCategory").value || state.minor_category || "",
                    floor: el("floor").value,
                    from_floor: el("fromFloor").value,
                    to_floor: el("toFloor").value,
                    facility_code_suffix: normalizeFacilitySuffix(el("facilityCodeSuffix").value),
                    selected_tag_name: el("candidate").value,
                    outliner_auto_organize: el("outlinerAutoOrganize").checked
                  };
                  Object.assign(state, nextState);
                  return nextState;
                }

                function normalizeFacilitySuffix(value) {
                  if (value === null || value === undefined || value === "") return "";
                  const parsed = Number.parseInt(String(value), 10);
                  if (Number.isNaN(parsed)) return "";
                  return String(Math.max(0, Math.min(99, parsed))).padStart(2, "0");
                }

                function requestOptions() {
                  if (window.sketchup) {
                    window.sketchup.optionsChanged(JSON.stringify(readState()));
                  }
                }

                function syncLatestOptions() {
                  requestOptions();
                }

                function fitDialogToContent() {
                  window.requestAnimationFrame(() => {
                    window.requestAnimationFrame(() => {
                      if (!window.sketchup || !window.sketchup.resizeDialog) return;
                      const workflow = document.querySelector(".workflow");
                      const bodyStyle = window.getComputedStyle(document.body);
                      const paddingBottom = Number.parseFloat(bodyStyle.paddingBottom) || 0;
                      const contentHeight = workflow ? Math.ceil(workflow.getBoundingClientRect().bottom + paddingBottom) : Math.ceil(document.body.scrollHeight);
                      const chromeHeight = Math.max(0, Math.ceil((window.outerHeight || 0) - (window.innerHeight || 0)));
                      window.sketchup.resizeDialog(contentHeight, chromeHeight);
                    });
                  });
                }

                function settingsApi() {
                  const frame = el("settingsFrame");
                  return frame && frame.contentWindow ? frame.contentWindow.TagApplierSettings : null;
                }

                function settingsInit(settingsPayload) {
                  pendingSettingsPayload = settingsPayload || pendingSettingsPayload || {};
                  const api = settingsApi();
                  if (api && api.init) api.init(pendingSettingsPayload);
                }

                function settingsSaveResult(result) {
                  const api = settingsApi();
                  if (api && api.saveResult) api.saveResult(result || {});
                  if (result && result.ok && result.payload && result.payload.settings) {
                    pendingSettingsPayload = result.payload.settings;
                  }
                }

                function settingsNormalizeResult(result) {
                  const api = settingsApi();
                  if (api && api.normalizeResult) api.normalizeResult(result || {});
                }

                function settingsOrganizeFoldersResult(result) {
                  const api = settingsApi();
                  if (api && api.organizeFoldersResult) api.organizeFoldersResult(result || {});
                }

                function settingsCatalogResult(result) {
                  const api = settingsApi();
                  if (result && result.ok && result.payload) pendingSettingsPayload = result.payload;
                  if (api && api.catalogResult) api.catalogResult(result || {});
                }

                function settingsImportPreviewResult(result) {
                  const api = settingsApi();
                  if (api && api.importPreviewResult) api.importPreviewResult(result || {});
                }

                function settingsImportApplyResult(result) {
                  const api = settingsApi();
                  if (result && result.ok && result.payload) pendingSettingsPayload = result.payload;
                  if (api && api.importApplyResult) api.importApplyResult(result || {});
                }

                function settingsWorkbookSaveResult(result) {
                  const api = settingsApi();
                  if (api && api.workbookSaveResult) api.workbookSaveResult(result || {});
                }

                function fitSettingsModalToContent() {
                  const panel = el("settingsModalPanel");
                  const frame = el("settingsFrame");
                  if (!panel || !frame || el("settingsModal").hidden) return;

                  window.requestAnimationFrame(() => {
                    window.requestAnimationFrame(() => {
                      const doc = frame.contentDocument;
                      if (!doc || !doc.body) return;

                      const documentHeight = Math.max(
                        doc.body.scrollHeight || 0,
                        doc.documentElement ? doc.documentElement.scrollHeight || 0 : 0
                      );
                      const header = panel.querySelector(".settings-modal-header");
                      const footer = panel.querySelector(".settings-modal-footer");
                      const chromeHeight =
                        (header ? header.offsetHeight : 0) +
                        (footer ? footer.offsetHeight : 0);
                      const maxHeight = Math.max(240, window.innerHeight - 32);
                      const targetHeight = Math.min(
                        maxHeight,
                        Math.max(240, chromeHeight + documentHeight + 2)
                      );

                      panel.style.height = `${targetHeight}px`;
                    });
                  });
                }

                function settingsPageChanged(page, title) {
                  activeSettingsPage = page || null;
                  el("settingsModalPanel").dataset.page = activeSettingsPage || "home";
                  el("settingsModalTitle").textContent = activeSettingsPage ? `SeoulSpace Tag Helper · ${title || "설정"}` : "SeoulSpace Tag Helper 설정";
                  el("settingsModalBack").hidden = !activeSettingsPage;
                  fitSettingsModalToContent();
                }

                function showSettingsHome() {
                  const api = settingsApi();
                  if (api && api.showSettingsHome) api.showSettingsHome();
                  else settingsPageChanged(null, "설정");
                }

                function openSettingsModal() {
                  settingsInit(payload && payload.settings ? payload.settings : pendingSettingsPayload);
                  showSettingsHome();
                  el("settingsModal").hidden = false;
                  document.body.classList.add("modal-open");
                  fitSettingsModalToContent();
                  el("settingsFrame").focus();
                }

                function closeSettingsModal() {
                  el("settingsModal").hidden = true;
                  document.body.classList.remove("modal-open");
                  el("settings").focus();
                }

                function saveSettingsModal() {
                  const api = settingsApi();
                  if (api && api.saveSettings) api.saveSettings();
                }

                function renderMinorList() {
                  const keyword = el("minorSearch").value.trim().toLowerCase();
                  const list = el("minorList");
                  list.innerHTML = "";
                  const matches = minorCategories.filter((name) => name.toLowerCase().includes(keyword));
                  if (matches.length === 0) {
                    const empty = document.createElement("div");
                    empty.className = "minor-empty";
                    empty.textContent = "검색 결과가 없습니다.";
                    list.appendChild(empty);
                    return;
                  }
                  matches.forEach((name) => {
                      const button = document.createElement("button");
                      button.type = "button";
                      button.className = "minor-item" + (name === state.minor_category ? " selected" : "");
                      button.textContent = name;
                      button.title = name;
                      button.setAttribute("aria-pressed", String(name === state.minor_category));
                      button.onclick = () => {
                        state.minor_category = name;
                        state.facility_code_suffix = "";
                        el("minorCategory").value = name;
                        renderMinorList();
                        requestOptions();
                      };
                      list.appendChild(button);
                  });
                }

                function renderResolution(resolution) {
                  const candidate = el("candidate");
                  const apply = el("apply");
                  const status = el("status");
                  const outlinerStatus = el("outlinerStatus");
                  const candidates = resolution.candidates || [];

                  resolutionStatus = resolution.status || "none";
                  resolutionMessage = resolution.message || "";

                  candidate.innerHTML = "";
                  candidates.forEach((tag) => {
                    const option = document.createElement("option");
                    option.value = tag.name;
                    option.textContent = tag.name;
                    option.dataset.outlinerPath = tag.outliner_path || "";
                    option.dataset.outlinerNodes = JSON.stringify(tag.outliner_nodes || []);
                    candidate.appendChild(option);
                  });
                  const preferredTag = resolution.selected_tag_name || state.selected_tag_name || "";
                  if (preferredTag && candidates.some((tag) => tag.name === preferredTag)) {
                    candidate.value = preferredTag;
                  }

                  el("candidateControl").hidden = candidates.length <= 1;
                  apply.disabled = resolutionStatus === "none";
                  status.className = "status status-value" + (resolutionStatus === "none" ? " none" : "");
                  outlinerStatus.className = "status status-value" + (resolutionStatus === "none" ? " none" : "");
                  syncOutlinerPreview();
                }

                function syncOutlinerPreview() {
                  const selected = el("candidate").selectedOptions[0];
                  const outlinerStatus = el("outlinerStatus");
                  state.selected_tag_name = selected ? selected.value : "";
                  el("status").textContent = selected ? selected.value : resolutionMessage;
                  outlinerStatus.classList.toggle("outliner-disabled", state.outliner_auto_organize === false);
                  if (state.outliner_auto_organize === false) {
                    outlinerStatus.textContent = "Outliner 자동 정리 사용하지 않음";
                  } else {
                    renderOutlinerTree(
                      selected ? selected.dataset.outlinerNodes || "[]" : "[]",
                      selected ? selected.dataset.outlinerPath || "" : ""
                    );
                  }
                  fitDialogToContent();
                }

                function renderOutlinerTree(serializedNodes, fallbackPath) {
                  const container = el("outlinerStatus");
                  let nodes = [];
                  try {
                    nodes = JSON.parse(serializedNodes || "[]");
                  } catch (_error) {
                    nodes = [];
                  }
                  if (!Array.isArray(nodes) || nodes.length === 0) {
                    nodes = String(fallbackPath || "")
                      .split("/")
                      .map((part, index) => ({ name: part.trim(), depth: index, solid: false, tag: null }))
                      .filter((node) => node.name);
                  }
                  container.innerHTML = "";
                  container.scrollTop = 0;
                  if (nodes.length === 0) return;

                  const tree = document.createElement("div");
                  tree.className = "outliner-tree";
                  tree.setAttribute("role", "tree");
                  nodes.forEach((nodeInfo, index) => {
                    const depth = Number.isFinite(Number(nodeInfo.depth)) ? Math.max(0, Number(nodeInfo.depth)) : index;
                    let hasPreviousSibling = false;
                    for (let previousIndex = index - 1; previousIndex >= 0; previousIndex -= 1) {
                      const previousDepth = Number(nodes[previousIndex].depth);
                      if (previousDepth < depth) break;
                      if (previousDepth === depth) {
                        hasPreviousSibling = true;
                        break;
                      }
                    }
                    let hasFollowingSibling = false;
                    for (let nextIndex = index + 1; nextIndex < nodes.length; nextIndex += 1) {
                      const nextDepth = Number(nodes[nextIndex].depth);
                      if (nextDepth < depth) break;
                      if (nextDepth === depth) {
                        hasFollowingSibling = true;
                        break;
                      }
                    }
                    const node = document.createElement("div");
                    node.className = "outliner-tree-node";
                    node.setAttribute("role", "treeitem");
                    node.setAttribute("aria-level", String(depth + 1));
                    node.style.paddingLeft = `${Math.max(0, depth - 1) * 18}px`;

                    const branch = document.createElement("span");
                    branch.className = "outliner-tree-branch";
                    branch.setAttribute("aria-hidden", "true");
                    if (hasPreviousSibling) branch.classList.add("has-previous");
                    if (hasFollowingSibling) branch.classList.add("has-next");

                    const icon = document.createElement("span");
                    icon.className = "outliner-tree-icon";
                    icon.textContent = "■";

                    const label = document.createElement("span");
                    label.className = "outliner-tree-label";
                    label.textContent = nodeInfo.name || "";

                    node.appendChild(branch);
                    node.appendChild(icon);
                    node.appendChild(label);

                    if (nodeInfo.solid === true) {
                      const solid = document.createElement("span");
                      solid.className = "outliner-tree-solid";
                      solid.textContent = "(Solid)";
                      node.appendChild(solid);
                    }

                    if (nodeInfo.tag && nodeInfo.tag.name) {
                      const badge = document.createElement("span");
                      const color = String(nodeInfo.tag.color || "").trim();
                      badge.className = "outliner-tree-tag";
                      badge.textContent = nodeInfo.tag.name;
                      if (color) {
                        badge.style.backgroundColor = color;
                        badge.style.color = tagBadgeTextColor(color);
                      }
                      node.appendChild(badge);
                    }
                    tree.appendChild(node);
                  });
                  container.appendChild(tree);
                }

                function tagBadgeTextColor(color) {
                  const value = String(color).trim();
                  const hex = value.match(/^#?([0-9a-f]{6})$/i);
                  const channels = hex
                    ? [hex[1].slice(0, 2), hex[1].slice(2, 4), hex[1].slice(4, 6)].map((part) => parseInt(part, 16))
                    : value.match(/\d+(?:\.\d+)?/g);
                  if (!channels || channels.length < 3) return "#ffffff";
                  const values = channels.slice(0, 3).map(Number);
                  const luminance = (values[0] * 299 + values[1] * 587 + values[2] * 114) / 1000;
                  return luminance > 175 ? "#111827" : "#ffffff";
                }

                function syncOutlinerToggle(value) {
                  const enabled = value !== false;
                  state.outliner_auto_organize = enabled;
                  el("outlinerAutoOrganize").checked = enabled;
                  el("outlinerAutoText").textContent = enabled ? "ON" : "OFF";
                  syncOutlinerPreview();
                }

                function syncDivision(settings) {
                  settings = settings || {};
                  const divisions = [{ value: "", label: "건축물 구분 선택" }].concat(
                    (settings.available_divisions || []).map((division) => ({ value: division, label: division }))
                  );
                  setOptions(el("division"), divisions, settings.division || "");
                }

                function resolvedTheme(theme) {
                  if (theme === "dark" || theme === "light") return theme;
                  return window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
                }

                function applyTheme(settings) {
                  const theme = settings && settings.theme ? settings.theme : "system";
                  document.body.classList.toggle("theme-dark", resolvedTheme(theme) === "dark");
                }

                function renderCategoryDetail(detail) {
                  detail = detail || {};
                  const wrap = el("facilityCodeWrap");
                  const prefix = el("facilityCodePrefix");
                  const suffix = el("facilityCodeSuffix");
                  const remarks = el("remarks");
                  const remarksWrap = el("remarksWrap");
                  const editable = detail.editable_facility_code_suffix === true;
                  const minorCode = detail.minor_code || "";
                  const prefixText = minorCode.replace(/\\d+$/, "");

                  wrap.hidden = !editable;
                  prefix.textContent = prefixText;
                  if (editable && !state.facility_code_suffix) {
                    state.facility_code_suffix = detail.default_facility_code_suffix || "";
                  }
                  suffix.value = editable ? normalizeFacilitySuffix(state.facility_code_suffix || detail.default_facility_code_suffix || "0") : "";

                  remarks.innerHTML = "";
                  (detail.remarks || []).forEach((text) => {
                    const div = document.createElement("div");
                    div.textContent = text;
                    remarks.appendChild(div);
                  });
                  remarksWrap.hidden = (detail.remarks || []).length === 0;
                  syncAttributeVisibility();
                }

                function applyVisibility() {
                  const detail = payload && payload.category_detail ? payload.category_detail : {};
                  const span = detail.floor_scope === "span";
                  el("floorControl").hidden = false;
                  el("floorLabel").textContent = span ? "층 범위" : "층";
                  el("singleFloorWrap").hidden = span;
                  el("rangeFloorWrap").hidden = !span;
                  syncAttributeVisibility();
                }

                function syncAttributeVisibility() {
                  const hasAttributes = !el("floorControl").hidden ||
                    !el("facilityCodeWrap").hidden ||
                    !el("remarksWrap").hidden;
                  el("attributeControls").hidden = !hasAttributes;
                  el("attributeEmpty").hidden = hasAttributes;
                }

                function renderBase(nextPayload) {
                  payload = nextPayload;
                  applyTheme(payload.settings || {});
                  Object.assign(state, payload.selection || {});
                  state.outliner_auto_organize = payload.settings ? payload.settings.outliner_auto_organize !== false : true;
                  minorCategories = sortMinorOptions(payload.minor_categories);

                  syncDivision(payload.settings || {});
                  syncOutlinerToggle(state.outliner_auto_organize);
                  state.major_category = setOptions(el("majorCategory"), payload.major_categories || [], state.major_category);
                  state.minor_category = setOptions(el("minorCategory"), minorCategories, state.minor_category);
                  state.floor = setOptions(el("floor"), payload.floors || [], state.floor);
                  state.from_floor = setOptions(el("fromFloor"), payload.floors || [], state.from_floor);
                  state.to_floor = setOptions(el("toFloor"), payload.floors || [], state.to_floor);
                  applyVisibility();
                  renderMinorList();
                  renderCategoryDetail(payload.category_detail || {});
                  renderResolution(payload.resolution || {});
                  fitDialogToContent();
                }

                function updateOptions(nextPayload) {
                  payload = Object.assign({}, payload || {}, nextPayload);
                  applyTheme(nextPayload.settings || (payload && payload.settings) || {});
                  Object.assign(state, nextPayload.selection || {});
                  if (nextPayload.settings && nextPayload.settings.outliner_auto_organize !== undefined) {
                    state.outliner_auto_organize = nextPayload.settings.outliner_auto_organize !== false;
                    syncOutlinerToggle(state.outliner_auto_organize);
                  }
                  minorCategories = sortMinorOptions(nextPayload.minor_categories);
                  syncDivision(nextPayload.settings || (payload && payload.settings) || {});
                  state.major_category = setOptions(el("majorCategory"), nextPayload.major_categories || [], state.major_category);
                  state.minor_category = setOptions(el("minorCategory"), minorCategories, state.minor_category);
                  state.floor = setOptions(el("floor"), nextPayload.floors || [], state.floor);
                  state.from_floor = setOptions(el("fromFloor"), nextPayload.floors || [], state.from_floor);
                  state.to_floor = setOptions(el("toFloor"), nextPayload.floors || [], state.to_floor);
                  applyVisibility();
                  renderMinorList();
                  renderCategoryDetail(nextPayload.category_detail || {});
                  renderResolution(nextPayload.resolution || {});
                  fitDialogToContent();
                }

                function init(nextPayload) {
                  renderBase(nextPayload);
                }

                function applyResult(result) {
                  el("message").textContent = result.message || "";
                  fitDialogToContent();
                }

                function divisionResult(result) {
                  if (!result.ok) {
                    el("message").textContent = result.message || "";
                    return;
                  }
                  renderBase(result.payload || {});
                }

                let eventsBound = false;

                function bindEvents() {
                  if (eventsBound) return;
                  eventsBound = true;

                  window.addEventListener("focus", syncLatestOptions);
                  el("division").addEventListener("change", () => {
                    if (window.sketchup) window.sketchup.setDivision(JSON.stringify({ division: el("division").value }));
                  });
                  ["majorCategory", "minorCategory", "floor", "fromFloor", "toFloor"].forEach((id) => {
                    el(id).addEventListener("change", () => {
                      if (id === "majorCategory") {
                        state.minor_category = "";
                        state.facility_code_suffix = "";
                      }
                      if (id === "minorCategory") {
                        state.minor_category = el("minorCategory").value;
                        state.facility_code_suffix = "";
                      }
                      requestOptions();
                    });
                  });
                  el("candidate").addEventListener("change", syncOutlinerPreview);
                  el("facilityCodeSuffix").addEventListener("input", () => {
                    const input = el("facilityCodeSuffix");
                    if (input.value === "") {
                      state.facility_code_suffix = "";
                      requestOptions();
                      return;
                    }

                    const parsed = Number.parseInt(input.value, 10);
                    if (Number.isNaN(parsed)) {
                      state.facility_code_suffix = "";
                      input.value = "";
                    } else {
                      const bounded = Math.max(0, Math.min(99, parsed));
                      state.facility_code_suffix = String(bounded).padStart(2, "0");
                      input.value = String(bounded);
                    }
                    requestOptions();
                  });
                  el("facilityCodeSuffix").addEventListener("blur", () => {
                    const input = el("facilityCodeSuffix");
                    input.value = normalizeFacilitySuffix(input.value || "0");
                    state.facility_code_suffix = input.value;
                    requestOptions();
                  });
                  el("minorSearch").addEventListener("input", renderMinorList);
                  el("minorList").addEventListener("wheel", (event) => {
                    if (!event.deltaY) return;
                    event.preventDefault();
                    el("minorList").scrollTop += event.deltaY * 0.6;
                  }, { passive: false });
                  el("outlinerAutoOrganize").addEventListener("change", () => {
                    state.outliner_auto_organize = el("outlinerAutoOrganize").checked;
                    syncOutlinerToggle(state.outliner_auto_organize);
                    if (window.sketchup) window.sketchup.setOutlinerAutoOrganize(String(state.outliner_auto_organize));
                  });
                  el("refreshSelection").addEventListener("click", syncLatestOptions);
                  ["floor", "fromFloor", "toFloor"].forEach((id) => {
                    el(id).addEventListener("mousedown", syncLatestOptions);
                    el(id).addEventListener("focus", syncLatestOptions);
                  });
                  el("apply").addEventListener("click", () => {
                    if (window.sketchup) window.sketchup.applyTag(JSON.stringify(readState()));
                  });
                  el("settingsFrame").srcdoc = settingsDocument;
                  el("settingsFrame").addEventListener("load", fitSettingsModalToContent);
                  el("settings").addEventListener("click", openSettingsModal);
                  el("settingsModalDone").addEventListener("click", closeSettingsModal);
                  el("settingsModalSave").addEventListener("click", saveSettingsModal);
                  el("settingsModalBack").addEventListener("click", showSettingsHome);
                  el("settingsModal").addEventListener("click", (event) => {
                    if (event.target === el("settingsModal")) closeSettingsModal();
                  });
                  document.addEventListener("keydown", (event) => {
                    if (event.key !== "Escape" || el("settingsModal").hidden) return;
                    if (activeSettingsPage) showSettingsHome(); else closeSettingsModal();
                  });
                  if (window.sketchup) window.sketchup.ready();
                }

                if (document.readyState === "loading") {
                  document.addEventListener("DOMContentLoaded", bindEvents);
                } else {
                  bindEvents();
                }

                return {
                  init,
                  updateOptions,
                  applyResult,
                  divisionResult,
                  settingsInit,
                  settingsSaveResult,
                  settingsNormalizeResult,
                  settingsOrganizeFoldersResult,
                  settingsCatalogResult,
                  settingsImportPreviewResult,
                  settingsImportApplyResult,
                  settingsWorkbookSaveResult,
                  settingsPageChanged,
                  closeSettingsModal
                };
              })();
            </script>
          </body>
          </html>
        HTML
      end
    end
  end
end
