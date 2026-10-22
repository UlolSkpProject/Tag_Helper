# encoding: UTF-8

module TagApplier
  module UI
    class SettingsDialog
      def self.embedded_html
        allocate.send(:html)
      end

      def initialize(app)
        @app = app
      end

      def show
        close
        @dialog = nil
        dialog.show
        schedule_payload(@app.settings_payload)
      end

      def close
        @dialog.close if dialog_visible?
        @dialog = nil
      end

      private

      def dialog
        @dialog ||= begin
          dlg = ::UI::HtmlDialog.new(
            dialog_title: 'SeoulSpace Tag Helper 설정',
            preferences_key: 'TagApplier.SettingsDialog',
            scrollable: true,
            resizable: true,
            width: 520,
            height: 760,
            style: ::UI::HtmlDialog::STYLE_DIALOG
          )
          dlg.set_html(html)
          register_callbacks(dlg)
          dlg
        end
      end

      def register_callbacks(dlg)
        dlg.add_action_callback('ready') { schedule_payload(@app.settings_payload) }
        dlg.add_action_callback('saveSettings') do |_context, json|
          result = @app.save_settings(JSON.parse(json))
          execute("window.TagApplierSettings.saveResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('normalizeExistingTags') do
          result = @app.normalize_existing_tags
          execute("window.TagApplierSettings.normalizeResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('organizeTagFolders') do
          result = @app.organize_all_tag_folders
          execute("window.TagApplierSettings.organizeFoldersResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('saveUserCategory') do |_context, json|
          result = @app.save_user_category(JSON.parse(json))
          execute("window.TagApplierSettings.catalogResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('deleteUserCategory') do |_context, json|
          result = @app.delete_user_category(JSON.parse(json))
          execute("window.TagApplierSettings.catalogResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('previewCatalogImport') do |_context, json|
          result = @app.preview_catalog_import(JSON.parse(json))
          execute("window.TagApplierSettings.importPreviewResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('applyCatalogImport') do |_context, json|
          result = @app.apply_catalog_import(JSON.parse(json))
          execute("window.TagApplierSettings.importApplyResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('saveCatalogWorkbook') do |_context, json|
          result = @app.save_catalog_workbook(JSON.parse(json))
          execute("window.TagApplierSettings.workbookSaveResult(#{JSON.generate(result)})")
        end
      end

      def push_payload(payload)
        execute("window.TagApplierSettings.init(#{JSON.generate(payload)})")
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
                --success: #3ebc71;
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
                --success: #3ebc71;
              }
              * { box-sizing: border-box; }
              body {
                margin: 0;
                padding: 16px 20px;
                font-family: "Pretendard", "Malgun Gothic", "Apple SD Gothic Neo", sans-serif;
                font-size: 13px;
                color: var(--text);
                background: var(--surface);
              }
              .field { margin-bottom: 16px; }
              label {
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
                min-height: 34px;
                padding: 6px 10px;
                border: 1px solid var(--border);
                border-radius: var(--radius);
                font: inherit;
                background: var(--surface-card);
                color: var(--text);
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
              .counts {
                display: grid;
                grid-template-columns: repeat(4, minmax(0, 1fr));
                align-items: end;
                gap: 10px;
              }
              .counts > div { min-width: 0; }
              @media (max-width: 470px) {
                .counts { grid-template-columns: repeat(2, minmax(0, 1fr)); }
              }
              .section-manager {
                border-top: 1px solid var(--border);
                padding-top: 14px;
              }
              .section-manager.after-divider {
                border-top: 0;
                padding-top: 0;
              }
              .section-toggle {
                width: 100%;
                min-width: 0;
                min-height: 34px;
                display: flex;
                align-items: center;
                gap: 8px;
                margin-bottom: 10px;
                padding: 0;
                border: 0;
                background: transparent;
                color: var(--text);
                text-align: left;
                cursor: pointer;
              }
              .section-toggle:hover {
                background: transparent;
                transform: none;
              }
              .section-arrow {
                width: 22px;
                height: 22px;
                display: inline-grid;
                place-items: center;
                border: 1px solid var(--border);
                border-radius: var(--radius);
                background: var(--surface-card);
                color: var(--primary);
                font-size: 13px;
                transition: transform 0.15s;
              }
              .section-arrow::before {
                content: "";
                width: 0;
                height: 0;
                border-top: 4px solid transparent;
                border-bottom: 4px solid transparent;
                border-left: 6px solid var(--primary);
              }
              .section-title {
                color: var(--muted);
                font-size: 11px;
                font-weight: 700;
                letter-spacing: 0.04em;
                text-transform: uppercase;
              }
              .section-manager:not(.collapsed) .section-arrow {
                transform: rotate(90deg);
              }
              .section-manager.collapsed .section-body {
                display: none;
              }
              .section-divider {
                height: 1px;
                margin: 14px 0;
                background: var(--border);
              }
              .boolean-options {
                grid-column: 1 / -1;
                display: flex;
                gap: 16px;
                align-items: center;
                min-height: 34px;
                padding: 2px 0;
              }
              .boolean-options-title {
                color: var(--muted);
                font-size: 11px;
                font-weight: 700;
                letter-spacing: 0.04em;
                text-transform: uppercase;
              }
              .hint {
                margin-top: 3px;
                color: var(--muted);
                font-size: 10px;
                line-height: 1.4;
              }
              .checkbox-row {
                display: flex;
                align-items: center;
                gap: 8px;
                min-height: 34px;
                padding: 6px 0;
                color: var(--text);
                font-weight: 600;
                font-size: 12px;
                letter-spacing: 0;
                text-transform: none;
                cursor: pointer;
              }
              .checkbox-row input {
                position: absolute;
                opacity: 0;
                width: 1px;
                min-height: 1px;
                height: 1px;
              }
              .check-box {
                width: 18px;
                height: 18px;
                border: 1px solid var(--border);
                border-radius: 4px;
                background: var(--surface-card);
              }
              .checkbox-row input:checked + .check-box {
                background: var(--primary);
                border-color: var(--primary);
              }
              .checkbox-row input:checked + .check-box::after {
                content: "";
                display: block;
                width: 5px;
                height: 9px;
                margin: 2px 0 0 5px;
                border: solid #fff;
                border-width: 0 2px 2px 0;
                transform: rotate(45deg);
              }
              .catalog-filter {
                display: grid;
                grid-template-columns: 1fr 1fr 1.4fr;
                gap: 8px;
                margin-bottom: 8px;
              }
              .spreadsheet-panel {
                margin-bottom: 12px;
                padding: 12px;
                border: 1px solid var(--border);
                border-radius: 8px;
                background: var(--surface-card);
              }
              .spreadsheet-heading {
                display: flex;
                align-items: flex-start;
                justify-content: space-between;
                gap: 12px;
                margin-bottom: 10px;
              }
              .spreadsheet-heading strong {
                display: block;
                margin-bottom: 3px;
                font-size: 13px;
              }
              .spreadsheet-heading span {
                color: var(--muted);
                font-size: 10px;
                line-height: 1.45;
              }
              .catalog-data-mode {
                flex: 0 0 auto;
                padding: 4px 7px;
                border: 1px solid var(--border);
                border-radius: 999px;
                color: var(--muted);
                background: var(--surface);
                font-size: 9px;
                font-weight: 700;
                white-space: nowrap;
              }
              .spreadsheet-actions {
                display: grid;
                grid-template-columns: repeat(3, minmax(0, 1fr));
                gap: 6px;
              }
              .spreadsheet-actions button {
                width: 100%;
                min-width: 0;
                min-height: 34px;
                padding: 7px 8px;
                font-size: 11px;
              }
              .catalog-list {
                max-height: 220px;
                overflow: auto;
                border: 1px solid var(--border);
                border-radius: var(--radius);
                background: var(--surface-card);
              }
              .catalog-row {
                display: grid;
                grid-template-columns: 70px minmax(0, 1fr) minmax(0, 1fr) 104px;
                gap: 8px;
                align-items: center;
                padding: 7px 8px;
                border-bottom: 1px solid var(--border);
                font-size: 12px;
              }
              .catalog-row:last-child { border-bottom: 0; }
              .catalog-group-title {
                width: 100%;
                min-width: 0;
                min-height: 32px;
                display: flex;
                align-items: center;
                justify-content: space-between;
                gap: 8px;
                padding: 0 10px;
                border-bottom: 1px solid var(--border);
                background: var(--surface);
                color: var(--muted);
                font-size: 10px;
                font-weight: 700;
                letter-spacing: 0.04em;
                text-transform: uppercase;
                cursor: pointer;
              }
              .catalog-group-title:hover {
                background: var(--primary-light);
                color: var(--primary);
                transform: none;
              }
              .catalog-group-arrow {
                width: 12px;
                height: 12px;
                display: inline-grid;
                place-items: center;
                transition: transform 0.15s;
              }
              .catalog-group-arrow::before {
                content: "";
                width: 0;
                height: 0;
                border-top: 4px solid transparent;
                border-bottom: 4px solid transparent;
                border-left: 6px solid currentColor;
              }
              .catalog-group-title[aria-expanded="true"] .catalog-group-arrow {
                transform: rotate(90deg);
              }
              .catalog-empty {
                padding: 10px;
                border-bottom: 1px solid var(--border);
                color: var(--muted);
                font-size: 12px;
              }
              .catalog-source {
                color: var(--muted);
                font-size: 10px;
                font-weight: 700;
                text-transform: uppercase;
              }
              .catalog-buttons {
                display: flex;
                gap: 4px;
                justify-content: flex-end;
              }
              .catalog-icon-button {
                width: 30px !important;
                min-width: 30px !important;
                height: 30px;
                min-height: 30px !important;
                display: inline-grid;
                place-items: center;
                padding: 0 !important;
                border: 1px solid var(--border);
                border-radius: var(--radius);
                background: var(--surface-card);
                color: var(--text);
                font-size: 14px;
                line-height: 1;
              }
              .catalog-icon-button:hover {
                background: var(--primary-light);
                color: var(--primary);
                transform: none;
              }
              .catalog-icon-button.danger {
                color: #b91c1c;
                border-color: #fecaca;
              }
              .catalog-buttons button {
                width: auto;
                min-width: 0;
                min-height: 30px;
                padding: 0 10px;
                font-size: 12px;
                white-space: nowrap;
              }
              .catalog-buttons button.danger {
                color: #b91c1c;
                border-color: #fecaca;
              }
              .floor-preview {
                min-height: 34px;
                display: flex;
                align-items: flex-start;
                gap: 10px;
                padding: 8px 10px;
                border: 0;
                border-left: 3px solid var(--border-focus);
                border-radius: 2px;
                background: var(--surface);
                color: var(--muted);
                line-height: 1.6;
                font-size: 12px;
                font-family: "Consolas", "Courier New", monospace;
                cursor: default;
                user-select: text;
              }
              .floor-preview::before {
                flex: 0 0 auto;
                content: "자동 생성";
                color: var(--muted);
                font-family: "Malgun Gothic", "Segoe UI", sans-serif;
                font-size: 10px;
                font-weight: 700;
                letter-spacing: 0.03em;
              }
              .floor-order-control {
                display: flex;
                align-items: center;
                gap: 12px;
              }
              .floor-order-control select {
                width: 210px;
                flex: 0 0 210px;
              }
              .floor-order-example {
                min-width: 0;
                color: var(--muted);
                font-size: 11px;
                white-space: nowrap;
              }
              .floor-order-example code {
                margin-left: 5px;
                color: var(--text);
                font-size: 11px;
              }
              .floor-format-example {
                min-height: 18px;
                margin-top: 5px;
                color: var(--muted);
                font-size: 10px;
                line-height: 1.5;
              }
              .suffix-control {
                display: grid;
                grid-template-columns: auto minmax(0, 1fr);
                align-items: center;
                gap: 10px;
                margin-top: 12px;
              }
              .suffix-check {
                display: inline-flex;
                align-items: center;
                gap: 7px;
                color: var(--text);
                font-size: 12px;
                font-weight: 700;
                cursor: pointer;
                white-space: nowrap;
              }
              .suffix-check input {
                width: 15px;
                height: 15px;
                min-height: 0;
                margin: 0;
                padding: 0;
                appearance: auto;
                -webkit-appearance: checkbox;
                accent-color: var(--primary);
              }
              .suffix-input:disabled {
                opacity: 0.5;
                background: var(--surface);
                cursor: not-allowed;
              }
              .actions {
                display: flex;
                justify-content: flex-end;
                margin-top: 16px;
              }
              button {
                min-width: 110px;
                min-height: 36px;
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
              button:hover {
                background: var(--primary-dark);
              }
              button.secondary {
                width: 100%;
                min-width: 0;
                background: var(--surface-card);
                color: var(--primary);
                border: 1px solid var(--primary);
              }
              button.secondary:hover {
                background: var(--primary-light);
              }
              .modal-backdrop {
                position: fixed;
                inset: 0;
                display: flex;
                align-items: center;
                justify-content: center;
                background: rgba(0, 0, 0, 0.55);
                z-index: 999;
              }
              .modal-backdrop.hidden { display: none; }
              .modal {
                width: 500px;
                max-width: calc(100vw - 40px);
                max-height: calc(100vh - 40px);
                overflow: hidden;
                background: var(--surface);
                border: 1px solid var(--border);
                border-radius: 12px;
              }
              .modal-header {
                display: flex;
                align-items: center;
                gap: 10px;
                padding: 16px 18px;
                border-bottom: 1px solid var(--border);
              }
              .modal-icon {
                width: 24px;
                height: 24px;
                display: flex;
                align-items: center;
                justify-content: center;
                border-radius: 50%;
                background: var(--primary-light);
                color: var(--primary);
                font-size: 13px;
                font-weight: 700;
                line-height: 1;
                padding-bottom: 1px;
              }
              .modal-title {
                font-size: 14px;
                font-weight: 700;
              }
              .modal-body {
                max-height: calc(100vh - 180px);
                overflow: auto;
                padding: 18px;
              }
              .modal-form {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 10px;
              }
              .modal-form .wide { grid-column: 1 / -1; }
              .modal-footer {
                display: flex;
                justify-content: flex-end;
                gap: 8px;
                padding: 14px 18px;
                border-top: 1px solid var(--border);
              }
              .modal-footer button {
                width: auto;
                min-width: 90px;
              }
              .import-preview-modal {
                width: min(780px, calc(100vw - 28px));
              }
              .import-preview-meta {
                color: var(--muted);
                font-size: 11px;
              }
              .import-summary {
                display: grid;
                grid-template-columns: repeat(2, minmax(0, 1fr));
                gap: 6px;
                margin-bottom: 12px;
              }
              .import-summary-item {
                padding: 8px 10px;
                border: 1px solid var(--border);
                border-radius: 6px;
                background: var(--surface-card);
              }
              .import-summary-item span {
                display: block;
                color: var(--muted);
                font-size: 10px;
              }
              .import-summary-item strong { font-size: 16px; }
              .import-preview-list {
                max-height: calc(100vh - 330px);
                overflow: auto;
                border: 1px solid var(--border);
                border-radius: 6px;
                background: var(--surface-card);
              }
              .import-preview-row {
                display: grid;
                grid-template-columns: 48px 58px minmax(120px, 0.9fr) minmax(180px, 1.35fr);
                gap: 8px;
                align-items: start;
                padding: 8px;
                border-bottom: 1px solid var(--border);
                font-size: 11px;
              }
              .import-preview-row:last-child { border-bottom: 0; }
              .import-preview-row.has-error { background: rgba(239, 68, 68, 0.07); }
              .import-status {
                display: inline-flex;
                align-items: center;
                justify-content: center;
                min-height: 22px;
                padding: 0 6px;
                border-radius: 999px;
                background: var(--primary-light);
                color: var(--primary);
                font-size: 10px;
                font-weight: 700;
              }
              .import-status.error { background: #fee2e2; color: #b91c1c; }
              .import-status.unchanged { background: var(--surface); color: var(--muted); }
              .import-row-title { font-weight: 700; }
              .import-row-code { color: var(--muted); }
              .import-row-messages div { margin-bottom: 3px; color: #b91c1c; }
              .import-row-messages .warning { color: #b45309; }
              .import-preview-note {
                margin-top: 10px;
                color: var(--muted);
                font-size: 10px;
                line-height: 1.45;
              }
              .message {
                margin-top: 10px;
                color: var(--success);
                font-size: 12px;
                font-weight: 500;
              }
              .message:empty { display: none; }
              .settings-navigation {
                display: grid;
                grid-template-columns: repeat(3, minmax(0, 1fr));
                gap: 10px;
                margin: 4px 0 16px;
                padding-top: 14px;
                border-top: 1px solid var(--border);
              }
              .settings-navigation-button {
                position: relative;
                display: flex;
                flex-direction: column;
                align-items: flex-start;
                justify-content: center;
                gap: 8px;
                width: 100%;
                min-height: 104px;
                padding: 14px;
                border: 1px solid var(--border);
                border-radius: 8px;
                color: var(--text);
                background: var(--surface-card);
                cursor: pointer;
                text-align: left;
              }
              .settings-navigation-button:hover {
                border-color: var(--primary);
                background: var(--primary-light);
              }
              .settings-navigation-button strong { font-size: 14px; }
              .settings-navigation-button span {
                color: var(--muted);
                font-size: 10px;
                line-height: 1.45;
              }
              .settings-navigation-button::after {
                position: absolute;
                right: 14px;
                bottom: 10px;
                color: var(--muted);
                content: "›";
                font-size: 22px;
                text-align: right;
              }
              .theme-choice {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 4px;
                padding: 4px;
                border: 1px solid var(--border);
                border-radius: 8px;
                background: var(--surface-card);
              }
              .theme-choice button {
                min-height: 34px;
                border: 0;
                border-radius: 6px;
                color: var(--muted);
                background: transparent;
                cursor: pointer;
                font-weight: 700;
              }
              .theme-choice button.selected {
                color: #fff;
                background: var(--primary);
              }
              #groupNameSettings,
              #catalogManager,
              #floorManager,
              #floorNameSettings,
              #movementFloorOrderField,
              #normalizeExistingTagsField,
              #organizeTagFoldersField,
              .section-divider { display: none; }
              body.settings-page-open > .field,
              body.settings-page-open > .settings-navigation,
              body.settings-page-open > .section-divider {
                display: none;
              }
              body.settings-page-catalog > #catalogManager,
              body.settings-page-catalog > #normalizeExistingTagsField,
              body.settings-page-catalog > #organizeTagFoldersField,
              body.settings-page-group > #groupNameSettings,
              body.settings-page-floor > #floorManager,
              body.settings-page-floor > #floorNameSettings,
              body.settings-page-floor > #movementFloorOrderField {
                display: block;
              }
              body.settings-page-open .section-toggle { display: none; }
              body.settings-page-open .section-manager {
                margin-bottom: 12px;
                padding-top: 0;
                border-top: 0;
              }
              .group-name-settings { gap: 12px; }
              .group-name-panel {
                padding: 14px;
                border: 1px solid var(--border);
                border-radius: 8px;
                background: var(--surface-card);
              }
              .group-name-panel h3 {
                margin: 0 0 12px;
                font-size: 14px;
              }
              .group-name-panel .field:last-child { margin-bottom: 0; }
              .group-name-panel + .group-name-panel { margin-top: 12px; }
              .floor-format-fields {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 10px;
              }
              .floor-format-fields .field { margin-bottom: 0; }
              .floor-names-grid {
                display: grid;
                grid-template-columns: repeat(2, minmax(0, 1fr));
                gap: 10px;
                margin-top: 8px;
              }
              .floor-name-card {
                min-width: 0;
                padding: 10px;
                border: 1px solid var(--border);
                border-radius: 8px;
                background: var(--surface-card);
              }
              .floor-name-card h4 { margin: 0 0 6px; font-size: 12px; }
              .floor-name-row { margin: 8px 0; min-width: 0; }
              .floor-name-row > label {
                display: block;
                margin-bottom: 5px;
                color: var(--muted);
                font-size: 11px;
              }
              .floor-name-select-line, .floor-name-add-line {
                display: flex;
                min-width: 0;
                gap: 4px;
                margin-top: 4px;
              }
              .floor-name-select-line select, .floor-name-add-line input {
                min-width: 0;
                width: 0;
                flex: 1 1 auto;
              }
              .floor-name-select-line button, .floor-name-add-line button {
                flex: 0 0 38px;
                padding: 0 4px;
                font-size: 10px;
              }
              .floor-name-settings {
                margin-top: 12px;
                padding-top: 12px;
                border-top: 1px solid var(--border);
              }
              .floor-name-settings h3 { margin: 0 0 8px; font-size: 13px; }
              .floor-name-settings > h4 { margin: 16px 0 8px; font-size: 12px; }
              .special-floor-name-section { margin-top: 10px; }
              .special-floor-name-section > strong { font-size: 11px; }
              .special-floor-name-section[hidden] { display: none; }
              .counts input[type="checkbox"] {
                width: 17px;
                height: 17px;
                min-height: 0;
                padding: 0;
                appearance: auto;
                -webkit-appearance: checkbox;
                accent-color: var(--primary);
              }
              body.embedded-settings > .actions { display: none; }
              #themeField { display: none !important; }
            </style>
          </head>
          <body>
            <div id="themeField" class="field">
              <label>테마</label>
              <input id="theme" type="hidden" value="light">
              <div id="themeChoice" class="theme-choice" role="group" aria-label="테마">
                <button type="button" data-theme="dark">다크</button>
                <button type="button" data-theme="light">라이트</button>
              </div>
            </div>
            <div id="groupNameSettings" class="group-name-settings">
              <section class="group-name-panel">
                <h3>모델링</h3>
                <div class="field">
                  <label for="rootGroupName">그룹 이름</label>
                  <input id="rootGroupName" type="text" autocomplete="off">
                </div>
              </section>
              <section class="group-name-panel">
                <h3>RM</h3>
                <div class="field">
                  <label for="rmRootGroupName">그룹 이름</label>
                  <input id="rmRootGroupName" type="text" autocomplete="off">
                </div>
              </section>
            </div>
            <div class="settings-navigation" aria-label="상세 설정">
              <button id="openGroupSettings" class="settings-navigation-button" type="button">
                <strong>그룹명 설정</strong>
                <span>모델링과 RM의 최상위 그룹 이름을 설정합니다.</span>
              </button>
              <button id="openFloorSettings" class="settings-navigation-button" type="button">
                <strong>층 설정</strong>
                <span>층 목록, TAG 순서와 모델링·RM 층 이름을 설정합니다.</span>
              </button>
              <button id="openCatalogSettings" class="settings-navigation-button" type="button">
                <strong>TAG 관리</strong>
                <span>Excel에서 분류를 가져오고 현재 목록을 관리합니다.</span>
              </button>
            </div>
            <div id="catalogManager" class="field section-manager collapsed">
              <button id="catalogToggle" class="section-toggle" type="button" aria-expanded="false">
                <span class="section-arrow"></span>
                <span class="section-title">분류 관리</span>
              </button>
              <div id="catalogBody" class="section-body">
                <div class="spreadsheet-panel">
                  <div class="spreadsheet-heading">
                    <div>
                      <strong>Excel로 TAG 관리</strong>
                      <span>Excel 파일의 내용으로 현재 분류 목록 전체를 교체합니다.</span>
                    </div>
                    <span id="catalogDataMode" class="catalog-data-mode">등록된 분류 0개</span>
                  </div>
                  <div class="spreadsheet-actions">
                    <button id="exportCatalogTemplate" class="secondary" type="button">빈 템플릿</button>
                    <button id="exportCatalogWorkbook" class="secondary" type="button">현재 목록 내보내기</button>
                    <button id="importCatalogWorkbook" type="button">Excel 가져오기</button>
                  </div>
                  <input id="catalogWorkbookInput" type="file" accept=".xlsx,.xlsm" hidden>
                </div>
                <div class="catalog-filter">
                  <select id="catalogFilterDivision"></select>
                  <select id="catalogFilterMajor"></select>
                  <input id="catalogFilterText" type="search" placeholder="검색: 중분류, 코드, 비고">
                </div>
                <div id="catalogList" class="catalog-list"></div>
              </div>
            </div>
            <div class="section-divider"></div>
            <div id="movementFloorOrderField" class="field">
              <label for="movementFloorOrder">층 범위 TAG 층 순서</label>
              <div class="floor-order-control">
                <select id="movementFloorOrder">
                  <option value="ascending">오름차순</option>
                  <option value="descending">내림차순</option>
                </select>
                <div class="floor-order-example">예시 <code id="movementFloorOrderExample">F01F02_MV_RC_02</code></div>
              </div>
            </div>
            <div id="floorManager" class="field section-manager after-divider collapsed">
              <button id="floorToggle" class="section-toggle" type="button" aria-expanded="false">
                <span class="section-arrow"></span>
                <span class="section-title">층 관리</span>
              </button>
              <div id="floorBody" class="section-body">
                <div class="field">
                  <label>층 목록</label>
                  <div class="counts">
                    <div>
                      <label for="groundCount">지상층</label>
                      <input id="groundCount" type="number" min="0" max="99" step="1">
                    </div>
                    <div>
                      <label for="basementCount">지하층</label>
                      <input id="basementCount" type="number" min="0" max="99" step="1">
                    </div>
                    <div>
                      <label for="lobbyEnabled">로비층 사용</label>
                      <input id="lobbyEnabled" type="checkbox">
                    </div>
                    <div>
                      <label for="roofEnabled">옥상층 사용</label>
                      <input id="roofEnabled" type="checkbox">
                    </div>
                  </div>
                </div>
                <div class="field">
                  <label for="floor">기본 층</label>
                  <select id="floor"></select>
                </div>
                <div class="field">
                  <label>층 목록 미리보기</label>
                  <div id="floorPreview" class="floor-preview"></div>
                </div>
              </div>
            </div>
            <section id="floorNameSettings" class="field floor-name-settings">
              <h3>층 이름 설정</h3>
              <div id="floorNamesGrid" class="floor-names-grid"></div>
              <h4>특수층</h4>
              <div id="lobbyNamesSection" class="special-floor-name-section">
                <strong>로비층</strong>
                <div id="lobbyNamesGrid" class="floor-names-grid"></div>
              </div>
              <div id="roofNamesSection" class="special-floor-name-section">
                <strong>옥상층</strong>
                <div id="roofNamesGrid" class="floor-names-grid"></div>
              </div>
            </section>
            <div id="normalizeExistingTagsField" class="field">
              <button id="normalizeExistingTags" class="secondary" type="button">기존 TAG 일괄 수정</button>
            </div>
            <div id="organizeTagFoldersField" class="field">
              <button id="organizeTagFolders" class="secondary" type="button">TAG 폴더 일괄 정리</button>
              <div class="hint">현재 구분과 객체코드표에 맞는 전체 TAG를 올바른 태그 폴더로 이동합니다.</div>
            </div>
            <div class="actions">
              <button id="save" type="button">저장</button>
            </div>
            <div id="message" class="message"></div>

            <div id="categoryModal" class="modal-backdrop hidden">
              <div class="modal">
                <div class="modal-header">
                  <div class="modal-icon">＋</div>
                  <div id="categoryModalTitle" class="modal-title">분류 추가</div>
                </div>
                <div class="modal-body">
                  <div class="modal-form">
                    <div>
                      <label for="modalCategoryDivision">구분</label>
                      <select id="modalCategoryDivision"></select>
                    </div>
                    <div>
                      <label for="modalMajorCategoryName">대분류</label>
                      <input id="modalMajorCategoryName" type="text" placeholder="예: 방재시설">
                    </div>
                    <div>
                      <label for="modalMajorCategoryCode">대분류 코드</label>
                      <input id="modalMajorCategoryCode" type="text" placeholder="예: FF, IP, MV">
                      <div class="hint">TAG 이름의 첫 코드: F01F01_FF_FC_01</div>
                    </div>
                    <div>
                      <label for="modalMinorCategoryName">중분류</label>
                      <input id="modalMinorCategoryName" type="text" placeholder="예: 소화전">
                    </div>
                    <div>
                      <label for="modalMinorCategoryCode">중분류 코드</label>
                      <input id="modalMinorCategoryCode" type="text" placeholder="예: FC_01, RM_01, WL">
                    </div>
                    <div>
                      <label for="modalFloorScope">층 선택</label>
                      <select id="modalFloorScope">
                        <option value="single">단일층</option>
                        <option value="span">층 범위</option>
                      </select>
                    </div>
                    <div class="boolean-options">
                      <div class="boolean-options-title">옵션</div>
                      <label class="checkbox-row">
                        <input id="modalEditableFacilitySuffix" type="checkbox">
                        <span class="check-box"></span>
                        <span>시설구분 번호 편집</span>
                      </label>
                      <label class="checkbox-row">
                        <input id="modalFirePoiTarget" type="checkbox">
                        <span class="check-box"></span>
                        <span>소방 POI 조사대상</span>
                      </label>
                    </div>
                    <div class="wide">
                      <label for="modalCategoryRemarks">비고</label>
                      <input id="modalCategoryRemarks" type="text" placeholder="여러 비고는 쉼표로 구분">
                    </div>
                  </div>
                </div>
                <div class="modal-footer">
                  <button id="cancelCategoryModal" class="secondary" type="button">Cancel</button>
                  <button id="saveCategoryModal" type="button">Save</button>
                </div>
              </div>
            </div>

            <div id="importPreviewModal" class="modal-backdrop hidden">
              <div class="modal import-preview-modal">
                <div class="modal-header">
                  <div class="modal-icon">↥</div>
                  <div>
                    <div class="modal-title">Excel 가져오기 미리보기</div>
                    <div id="importPreviewMeta" class="import-preview-meta"></div>
                  </div>
                </div>
                <div class="modal-body">
                  <div id="importSummary" class="import-summary"></div>
                  <div id="importPreviewList" class="import-preview-list"></div>
                  <div id="importPreviewNote" class="import-preview-note"></div>
                </div>
                <div class="modal-footer">
                  <button id="cancelImportPreview" class="secondary" type="button">취소</button>
                  <button id="applyCatalogImport" type="button" disabled>전체 교체</button>
                </div>
              </div>
            </div>

            <script>
              #{File.read(File.join(__dir__, 'vendor', 'xlsx.full.min.js'), encoding: 'UTF-8')}
            </script>
            <script>
              #{File.read(File.join(__dir__, 'external_file_drop_guard.js'), encoding: 'UTF-8')}

              initExternalFileDropGuard();

              window.TagApplierSettings = (() => {
                const el = (id) => document.getElementById(id);
                let latestPayload = {};
                let catalogAdmin = { categories: [] };
                const catalogGroupCollapsed = { base: false, user: false };
                let pendingImportToken = null;
                const catalogColumns = [
                  { key: "division", label: "구분", width: 16 },
                  { key: "major_category", label: "대분류", width: 20 },
                  { key: "major_code", label: "대분류 코드", width: 14 },
                  { key: "minor_category", label: "중분류", width: 28 },
                  { key: "minor_code", label: "중분류 코드", width: 16 },
                  { key: "floor_scope", label: "층 방식", width: 12 },
                  { key: "editable_facility_code_suffix", label: "시설번호 편집", width: 14 },
                  { key: "fire_poi", label: "소방 POI", width: 12 },
                  { key: "remarks", label: "비고", width: 42 }
                ];
                function bridge() {
                  if (window.sketchup) return window.sketchup;
                  if (window.parent && window.parent !== window && window.parent.sketchup) return window.parent.sketchup;
                  return null;
                }

                function resolvedTheme(theme) {
                  if (theme === "dark" || theme === "light") return theme;
                  return window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
                }

                function applyTheme(theme) {
                  document.body.classList.toggle("theme-dark", resolvedTheme(theme) === "dark");
                }

                function syncThemeChoice(theme) {
                  document.querySelectorAll("[data-theme]").forEach((button) => {
                    const selected = button.dataset.theme === theme;
                    button.classList.toggle("selected", selected);
                    button.setAttribute("aria-pressed", String(selected));
                  });
                }

                function defaultFloorName(prefix, index) {
                  return prefix + String(index).padStart(2, "0");
                }

                const floorNameKeys = [
                  { scope: "modeling", title: "모델링", fields: [
                    ["modeling_ground", "지상층", "1F"], ["modeling_basement", "지하층", "B1"]
                  ] },
                  { scope: "rm", title: "RM", fields: [
                    ["rm_ground", "지상층", "1F RM"], ["rm_basement", "지하층", "B1 RM"]
                  ] }
                ];
                const specialNameKeys = {
                  lobby: [["modeling_lobby", "모델링", "LB"], ["rm_lobby", "RM", "LB RM"]],
                  roof: [["modeling_roof", "모델링", "RF"], ["rm_roof", "RM", "RF RM"]]
                };

                function floorNameRow(config) {
                  const [key, label, example] = config;
                  const row = document.createElement("div");
                  row.className = "floor-name-row";
                  row.dataset.floorNameKind = key;
                  const name = document.createElement("label");
                  name.textContent = label;
                  const selectLine = document.createElement("div");
                  selectLine.className = "floor-name-select-line";
                  const select = document.createElement("select");
                  const remove = document.createElement("button");
                  remove.type = "button";
                  remove.textContent = "삭제";
                  remove.className = "floor-name-remove";
                  selectLine.append(select, remove);
                  const addLine = document.createElement("div");
                  addLine.className = "floor-name-add-line";
                  const input = document.createElement("input");
                  input.type = "text";
                  input.maxLength = 80;
                  input.placeholder = "예: " + example;
                  const add = document.createElement("button");
                  add.type = "button";
                  add.textContent = "추가";
                  add.className = "floor-name-add";
                  addLine.append(input, add);
                  row.append(name, selectLine, addLine);
                  return row;
                }

                function buildFloorNameFields() {
                  const grid = el("floorNamesGrid");
                  grid.innerHTML = "";
                  floorNameKeys.forEach((config) => {
                    const card = document.createElement("div");
                    card.className = "floor-name-card";
                    const title = document.createElement("h4");
                    title.textContent = config.title;
                    card.appendChild(title);
                    config.fields.forEach((field) => card.appendChild(floorNameRow(field)));
                    grid.appendChild(card);
                  });
                  ["lobby", "roof"].forEach((kind) => {
                    const target = el(kind + "NamesGrid");
                    target.innerHTML = "";
                    specialNameKeys[kind].forEach((config) => {
                      const card = document.createElement("div");
                      card.className = "floor-name-card";
                      card.appendChild(floorNameRow(config));
                      target.appendChild(card);
                    });
                  });
                }

                function renderFloorNames(names) {
                  document.querySelectorAll(".floor-name-row").forEach((row) => {
                    const key = row.dataset.floorNameKind;
                    const item = names && names[key] || {};
                    const select = row.querySelector("select");
                    select.innerHTML = "";
                    (item.values || []).forEach((value) => {
                      const option = document.createElement("option");
                      option.value = value;
                      option.textContent = value;
                      select.appendChild(option);
                    });
                    select.value = item.selected || "";
                    row.querySelector(".floor-name-remove").disabled = select.options.length <= 1;
                  });
                }

                function readFloorNames() {
                  const result = {};
                  document.querySelectorAll(".floor-name-row").forEach((row) => {
                    const select = row.querySelector("select");
                    result[row.dataset.floorNameKind] = {
                      values: Array.from(select.options).map((option) => option.value),
                      selected: select.value
                    };
                  });
                  return result;
                }

                function changeFloorName(row, action) {
                  const select = row.querySelector("select");
                  let values = Array.from(select.options).map((option) => option.value);
                  if (action === "add") {
                    const input = row.querySelector("input");
                    const value = input.value.trim();
                    const special = /_(lobby|roof)$/.test(row.dataset.floorNameKind);
                    if (!value || (!special && !/[0-9]+/.test(value))) return;
                    if (!values.includes(value)) values.push(value);
                    renderFloorNames(Object.assign(readFloorNames(), {
                      [row.dataset.floorNameKind]: { values, selected: value }
                    }));
                    input.value = "";
                    input.focus();
                  } else if (values.length > 1) {
                    values = values.filter((value) => value !== select.value);
                    renderFloorNames(Object.assign(readFloorNames(), {
                      [row.dataset.floorNameKind]: { values, selected: values[0] }
                    }));
                  }
                  rebuildFloors();
                }

                function syncSpecialNameVisibility() {
                  el("lobbyNamesSection").hidden = !el("lobbyEnabled").checked;
                  el("roofNamesSection").hidden = !el("roofEnabled").checked;
                }

                function renderMovementFloorOrderExample() {
                  el("movementFloorOrderExample").textContent = el("movementFloorOrder").value === "descending"
                    ? "F02F01_MV_RC_02"
                    : "F01F02_MV_RC_02";
                }

                function generatedFloors(groundCount = countValue("groundCount", 1), basementCount = countValue("basementCount", 0)) {
                  const floors = [];
                  for (let i = basementCount; i >= 1; i -= 1) floors.push(defaultFloorName("B", i));
                  const lobby = el("lobbyEnabled").checked;
                  if (lobby) floors.push("F01");
                  for (let i = 1; i <= groundCount; i += 1) floors.push(defaultFloorName("F", i + (lobby ? 1 : 0)));
                  if (el("roofEnabled").checked) floors.push(defaultFloorName("F", groundCount + (lobby ? 1 : 0) + 1));
                  return floors;
                }

                function displayFloorName(code) {
                  const match = code.match(/^([FB])([0-9]{2})$/);
                  if (!match) return code;
                  const number = Number(match[2]);
                  const isLobby = el("lobbyEnabled").checked;
                  const isRoof = el("roofEnabled").checked &&
                    number === countValue("groundCount", 1) + (isLobby ? 1 : 0) + 1 && match[1] === "F";
                  const kind = match[1] === "B" ? "basement"
                    : isLobby && number === 1 ? "lobby"
                    : isRoof ? "roof" : "ground";
                  const scope = "modeling_" + kind;
                  const row = document.querySelector('.floor-name-row[data-floor-name-kind="' + scope + '"]');
                  const selected = row && row.querySelector("select").value || "";
                  if (kind === "lobby" || kind === "roof") return selected || code;
                  const physical = kind === "ground" ? number - (isLobby ? 1 : 0) : number;
                  return selected.replace(/[0-9]+/, (digits) => String(physical).padStart(digits.length, "0")) || code;
                }

                function boundedCount(value) {
                  if (value === "") return null;
                  const parsed = Number.parseInt(value, 10);
                  if (Number.isNaN(parsed)) return null;
                  return Math.max(0, Math.min(99, parsed));
                }

                function countValue(id, fallback) {
                  const count = boundedCount(el(id).value);
                  return count === null ? fallback : count;
                }

                function setDefaultFloorOptions(selected) {
                  const select = el("floor");
                  const floors = normalizeFloors(generatedFloors());
                  select.innerHTML = "";
                  floors.forEach((floor) => {
                    const option = document.createElement("option");
                    option.value = floor;
                    option.textContent = floor + " · " + displayFloorName(floor);
                    option.selected = floor === selected;
                    select.appendChild(option);
                  });
                  if (!floors.includes(select.value)) select.value = floors[0] || "F01";
                }

                function renderFloorInputs(floors, selectedFloor) {
                  el("floorPreview").textContent = floors.map((code) => code + " · " + displayFloorName(code)).join(" → ");
                  setDefaultFloorOptions(selectedFloor);
                }

                function normalizeFloors(floors) {
                  const seen = {};
                  return floors.map((floor) => String(floor).trim()).filter((floor) => {
                    if (!floor || seen[floor]) return false;
                    seen[floor] = true;
                    return true;
                  });
                }

                function rebuildFloors() {
                  renderFloorInputs(generatedFloors(), el("floor").value);
                }

                function setSelectOptions(select, values, selected) {
                  select.innerHTML = "";
                  values.forEach((value) => {
                    const option = document.createElement("option");
                    option.value = value;
                    option.textContent = value;
                    option.selected = value === selected;
                    select.appendChild(option);
                  });
                  if (!values.includes(select.value) && values.length > 0) select.value = values[0];
                }

                function categoryKey(category) {
                  return [category.division, category.major_category, category.minor_category].map((value) => String(value || "").trim()).join("\\u0000");
                }

                function effectiveCatalogCategories() {
                  const merged = new Map();
                  (catalogAdmin.categories || []).forEach((category) => merged.set(categoryKey(category), category));
                  return Array.from(merged.values());
                }

                function workbookRows(categories) {
                  return categories.map((category) => ({
                    division: category.division || "",
                    major_category: category.major_category || "",
                    major_code: category.major_code || "",
                    minor_category: category.minor_category || "",
                    minor_code: category.minor_code || "",
                    floor_scope: category.floor_scope === "span" ? "span" : "single",
                    editable_facility_code_suffix: category.editable_facility_code_suffix === true ? "TRUE" : "FALSE",
                    fire_poi: category.fire_poi === true ? "TRUE" : "FALSE",
                    remarks: Array.isArray(category.remarks) ? category.remarks.join(" | ") : String(category.remarks || "")
                  }));
                }

                function buildCatalogWorkbook(categories) {
                  const rows = workbookRows(categories);
                  const data = [catalogColumns.map((column) => column.label)];
                  rows.forEach((row) => data.push(catalogColumns.map((column) => row[column.key])));
                  const sheet = XLSX.utils.aoa_to_sheet(data);
                  sheet["!cols"] = catalogColumns.map((column) => ({ wch: column.width }));
                  sheet["!autofilter"] = { ref: `A1:I${Math.max(1, data.length)}` };

                  const guide = XLSX.utils.aoa_to_sheet([
                    ["SeoulSpace Tag Helper 객체코드표", "Extension 전용 XLSX 형식 v1"],
                    ["사용 방법", "객체코드 시트에 전체 분류 목록을 작성한 뒤 TAG 관리 > Excel 가져오기를 사용하세요."],
                    ["가져오기 방식", "현재 등록된 목록을 모두 삭제하고 객체코드 시트의 내용으로 전체 교체합니다. 헤더만 있으면 목록을 비웁니다."],
                    ["형식 확인", "첫 번째 시트의 1행이 다음 9개 열과 순서까지 같아야 합니다: 구분, 대분류, 대분류 코드, 중분류, 중분류 코드, 층 방식, 시설번호 편집, 소방 POI, 비고"],
                    ["층 방식", "single: 단일층 / span: 시작층과 종료층"],
                    ["옵션 값", "시설번호 편집과 소방 POI는 TRUE 또는 FALSE"],
                    ["코드 규칙", "영문 대문자, 숫자, 밑줄(_)만 사용"],
                    ["비고", "여러 비고는 | 또는 줄바꿈으로 구분"],
                    ["예시", "지하철 | 이동시설 | MV | 에스컬레이터 | FC_03 | span | FALSE | FALSE"]
                  ]);
                  guide["!cols"] = [{ wch: 16 }, { wch: 92 }];

                  const workbook = XLSX.utils.book_new();
                  XLSX.utils.book_append_sheet(workbook, sheet, "객체코드");
                  XLSX.utils.book_append_sheet(workbook, guide, "안내");
                  workbook.Props = { Title: "SeoulSpace Tag Helper 객체코드표", Subject: "Extension 전용 객체코드 데이터" };
                  return workbook;
                }

                function requestWorkbookSave(filename, categories) {
                  try {
                    const base64 = XLSX.write(buildCatalogWorkbook(categories), { bookType: "xlsx", type: "base64", compression: true });
                    const sketchup = bridge();
                    if (sketchup) sketchup.saveCatalogWorkbook(JSON.stringify({ filename, base64 }));
                  } catch (error) {
                    el("message").textContent = `Excel 생성 실패: ${error.message || error}`;
                  }
                }

                function templateRowsFromSheet(sheet) {
                  const matrix = XLSX.utils.sheet_to_json(sheet, { header: 1, defval: "", raw: false });
                  const expectedHeaders = catalogColumns.map((column) => column.label);
                  const header = matrix[0] || [];
                  const validHeader = expectedHeaders.every((label, index) => String(header[index] || "").trim() === label)
                    && header.slice(expectedHeaders.length).every((value) => String(value || "").trim() === "");
                  if (!validHeader) throw new Error("1행 형식이 올바르지 않습니다. 구분, 대분류, 대분류 코드, 중분류, 중분류 코드, 층 방식, 시설번호 편집, 소방 POI, 비고 순서인지 확인하세요.");

                  return matrix.slice(1).map((row, index) => {
                    const item = { source_row: index + 2 };
                    catalogColumns.forEach((column, columnIndex) => {
                      item[column.key] = row[columnIndex] || "";
                    });
                    return item;
                  }).filter((row) => [row.division, row.major_category, row.major_code, row.minor_category, row.minor_code].some((value) => String(value || "").trim()));
                }

                async function readWorkbook(file) {
                  if (!file) return null;
                  const bytes = await file.arrayBuffer();
                  return XLSX.read(bytes, { type: "array", cellDates: false });
                }

                async function previewTemplateWorkbook(file) {
                  try {
                    const workbook = await readWorkbook(file);
                    const sheetName = workbook.SheetNames[0];
                    if (!sheetName) throw new Error("Excel 파일에 시트가 없습니다.");
                    const rows = templateRowsFromSheet(workbook.Sheets[sheetName]);
                    const sketchup = bridge();
                    if (sketchup) sketchup.previewCatalogImport(JSON.stringify({
                      source: "template",
                      filename: file.name,
                      rows
                    }));
                  } catch (error) {
                    el("message").textContent = `Excel 읽기 실패: ${error.message || error}`;
                  }
                }

                function renderCatalog(payload) {
                  latestPayload = payload || latestPayload || {};
                  catalogAdmin = latestPayload.catalog_admin || { categories: [] };
                  el("catalogDataMode").textContent = `등록된 분류 ${(catalogAdmin.categories || []).length}개`;
                  renderCatalogFilters();
                  renderCatalogList();
                }

                function renderCatalogFilters() {
                  const categories = catalogAdmin.categories || [];
                  const currentDivision = el("catalogFilterDivision").value || "";
                  const currentMajor = el("catalogFilterMajor").value || "";
                  const divisions = ["", ...Array.from(new Set(categories.map((category) => category.division || "").filter(Boolean)))];
                  setSelectOptions(el("catalogFilterDivision"), divisions, currentDivision);
                  el("catalogFilterDivision").options[0].textContent = "전체 구분";

                  const selectedDivision = el("catalogFilterDivision").value;
                  const majorSource = selectedDivision ? categories.filter((category) => category.division === selectedDivision) : categories;
                  const majors = ["", ...Array.from(new Set(majorSource.map((category) => category.major_category || "").filter(Boolean)))];
                  setSelectOptions(el("catalogFilterMajor"), majors, currentMajor);
                  el("catalogFilterMajor").options[0].textContent = "전체 대분류";
                  Array.from(el("catalogFilterMajor").options).forEach((option) => {
                    if (!option.value) return;
                    const category = majorSource.find((item) => item.major_category === option.value);
                    if (category) option.textContent = `${category.major_category || ""} (${category.major_code || ""})`;
                  });
                }

                function filteredCatalogCategories() {
                  const selectedDivision = el("catalogFilterDivision").value;
                  const selectedMajor = el("catalogFilterMajor").value;
                  const keyword = el("catalogFilterText").value.trim().toLowerCase();
                  return (catalogAdmin.categories || []).filter((category) => {
                    if (selectedDivision && category.division !== selectedDivision) return false;
                    if (selectedMajor && category.major_category !== selectedMajor) return false;
                    if (!keyword) return true;
                    return [
                      category.division,
                      category.major_category,
                      category.major_code,
                      category.minor_category,
                      category.minor_code,
                      category.floor_scope_explicit === true ? (category.floor_scope === "span" ? "층 범위" : "단일층") : "",
                      category.source,
                      category.fire_poi ? "소방 POI 조사대상" : "",
                      ...(category.remarks || [])
                    ].some((value) => String(value || "").toLowerCase().includes(keyword));
                  });
                }

                function renderCatalogList() {
                  const list = el("catalogList");
                  list.innerHTML = "";
                  const categories = filteredCatalogCategories();
                  appendCatalogGroup(list, "등록된 분류", categories);
                }

                function appendCatalogGroup(list, title, groupKey, categories) {
                  if (categories === undefined) {
                    categories = groupKey;
                    groupKey = title;
                  }
                  const collapsed = catalogGroupCollapsed[groupKey] === true;
                  const header = document.createElement("button");
                  const titleText = document.createElement("span");
                  const countText = document.createElement("span");
                  const arrow = document.createElement("span");
                  header.className = "catalog-group-title";
                  header.type = "button";
                  header.setAttribute("aria-expanded", String(!collapsed));
                  titleText.textContent = title;
                  countText.textContent = String(categories.length);
                  arrow.className = "catalog-group-arrow";
                  header.appendChild(titleText);
                  header.appendChild(countText);
                  header.appendChild(arrow);
                  header.onclick = () => {
                    catalogGroupCollapsed[groupKey] = !catalogGroupCollapsed[groupKey];
                    renderCatalogList();
                  };
                  list.appendChild(header);

                  if (collapsed) return;

                  if (categories.length === 0) {
                    const empty = document.createElement("div");
                    empty.className = "catalog-empty";
                    empty.textContent = "표시할 분류가 없습니다.";
                    list.appendChild(empty);
                    return;
                  }

                  categories.forEach((category) => {
                    const row = document.createElement("div");
                    row.className = "catalog-row";

                    const source = document.createElement("div");
                    source.className = "catalog-source";
                    source.textContent = "xlsx";

                    const major = document.createElement("div");
                    major.textContent = `${category.division || ""} / ${category.major_category || ""} (${category.major_code || ""})`;

                    const minor = document.createElement("div");
                    const floorScope = category.floor_scope_explicit === true ? (category.floor_scope === "span" ? "층 범위" : "단일층") : "";
                    const floorSuffix = floorScope ? " · " + floorScope : "";
                    minor.textContent = `${category.minor_category || ""} (${category.minor_code || ""})${floorSuffix}${category.fire_poi ? " · 소방 POI" : ""}`;

                    const buttons = document.createElement("div");
                    buttons.className = "catalog-buttons";

                    if (category.editable) {
                      const copy = document.createElement("button");
                      copy.type = "button";
                      copy.className = "catalog-icon-button";
                      copy.title = "복사";
                      copy.textContent = "📋";
                      copy.onclick = () => copyCategory(category);
                      buttons.appendChild(copy);
                    }

                    const edit = document.createElement("button");
                    edit.type = "button";
                    edit.className = "catalog-icon-button";
                    edit.title = category.editable ? "수정" : "복사";
                    edit.textContent = category.editable ? "✏️" : "📋";
                    edit.onclick = category.editable ? () => editCategory(category) : () => copyCategory(category);
                    buttons.appendChild(edit);

                    if (category.editable) {
                      const del = document.createElement("button");
                      del.type = "button";
                      del.className = "catalog-icon-button danger";
                      del.title = "삭제";
                      del.onclick = () => deleteCategory(category);
                      del.textContent = "🗑️";
                      buttons.appendChild(del);
                    }

                    row.appendChild(source);
                    row.appendChild(major);
                    row.appendChild(minor);
                    row.appendChild(buttons);
                    list.appendChild(row);
                  });
                }

                function openCategoryModal(title, category = {}) {
                  el("categoryModalTitle").textContent = title;
                  fillCategoryForm(category);
                  el("categoryModal").classList.remove("hidden");
                }

                function closeCategoryModal() {
                  el("categoryModal").classList.add("hidden");
                }

                function copyCategory(category) {
                  openCategoryModal("분류 복사", category);
                }

                function editCategory(category) {
                  openCategoryModal("분류 수정", category);
                }

                function fillCategoryForm(category) {
                  setSelectOptions(el("modalCategoryDivision"), latestPayload.available_divisions || [], category.division || latestPayload.division || "");
                  el("modalMajorCategoryName").value = category.major_category || "";
                  el("modalMajorCategoryCode").value = category.major_code || "";
                  el("modalMinorCategoryName").value = category.minor_category || "";
                  el("modalMinorCategoryCode").value = category.minor_code || "";
                  el("modalFloorScope").value = category.floor_scope === "span" ? "span" : "single";
                  el("modalEditableFacilitySuffix").checked = category.editable_facility_code_suffix === true;
                  el("modalFirePoiTarget").checked = category.fire_poi === true;
                  el("modalCategoryRemarks").value = (category.remarks || []).join(", ");
                }

                function readCategoryPayload() {
                  return {
                    division: el("modalCategoryDivision").value,
                    major_category: el("modalMajorCategoryName").value.trim(),
                    major_code: el("modalMajorCategoryCode").value.trim(),
                    minor_category: el("modalMinorCategoryName").value.trim(),
                    minor_code: el("modalMinorCategoryCode").value.trim(),
                    floor_scope: el("modalFloorScope").value,
                    editable_facility_code_suffix: el("modalEditableFacilitySuffix").checked,
                    fire_poi: el("modalFirePoiTarget").checked,
                    remarks: el("modalCategoryRemarks").value.split(",").map((text) => text.trim()).filter(Boolean)
                  };
                }

                function deleteCategory(category) {
                  if (!category.editable) return;
                  const sketchup = bridge();
                  if (sketchup) sketchup.deleteUserCategory(JSON.stringify(category));
                }

                function catalogResult(result) {
                  if (!result.ok) {
                    el("message").textContent = result.message || "분류 저장 실패";
                    return;
                  }
                  init(result.payload || latestPayload);
                  el("message").textContent = "분류 저장 완료";
                }

                function summaryItem(label, count) {
                  const item = document.createElement("div");
                  const name = document.createElement("span");
                  const value = document.createElement("strong");
                  item.className = "import-summary-item";
                  name.textContent = label;
                  value.textContent = String(count || 0);
                  item.appendChild(name);
                  item.appendChild(value);
                  return item;
                }

                function renderImportPreview(preview) {
                  pendingImportToken = preview.token || null;
                  el("importPreviewMeta").textContent = `Extension 전용 형식 · ${preview.filename || "선택한 파일"}`;
                  const summary = preview.summary || {};
                  const summaryBox = el("importSummary");
                  summaryBox.innerHTML = "";
                  summaryBox.appendChild(summaryItem("가져올 분류", summary.ready));
                  summaryBox.appendChild(summaryItem("오류", summary.error));

                  const list = el("importPreviewList");
                  list.innerHTML = "";
                  const labels = { ready: "정상", error: "오류" };
                  (preview.rows || []).forEach((row) => {
                    const item = document.createElement("div");
                    const rowNumber = document.createElement("div");
                    const status = document.createElement("span");
                    const category = document.createElement("div");
                    const messages = document.createElement("div");
                    item.className = `import-preview-row${row.status === "error" ? " has-error" : ""}`;
                    rowNumber.textContent = row.row ? `${row.row}행` : "기존";
                    status.className = `import-status ${row.status || ""}`;
                    status.textContent = labels[row.status] || row.status || "";

                    const title = document.createElement("div");
                    const code = document.createElement("div");
                    title.className = "import-row-title";
                    code.className = "import-row-code";
                    title.textContent = `${row.division || "-"} / ${row.major_category || "-"} / ${row.minor_category || "-"}`;
                    code.textContent = `${row.major_code || "-"} / ${row.minor_code || "-"}`;
                    category.appendChild(title);
                    category.appendChild(code);

                    messages.className = "import-row-messages";
                    (row.errors || []).forEach((text) => {
                      const message = document.createElement("div");
                      message.textContent = text;
                      messages.appendChild(message);
                    });
                    (row.warnings || []).forEach((text) => {
                      const message = document.createElement("div");
                      message.className = "warning";
                      message.textContent = text;
                      messages.appendChild(message);
                    });

                    item.appendChild(rowNumber);
                    item.appendChild(status);
                    item.appendChild(category);
                    item.appendChild(messages);
                    list.appendChild(item);
                  });
                  if ((preview.rows || []).length === 0) {
                    const empty = document.createElement("div");
                    empty.className = "catalog-empty";
                    empty.textContent = "데이터 행이 없습니다. 적용하면 현재 분류 목록을 모두 비웁니다.";
                    list.appendChild(empty);
                  }
                  el("importPreviewNote").textContent = "현재 등록된 분류는 모두 삭제되고 이 XLSX의 내용으로 전체 교체됩니다.";
                  el("applyCatalogImport").textContent = (preview.rows || []).length === 0 ? "전체 비우기" : "전체 교체";
                  el("applyCatalogImport").disabled = preview.can_apply !== true || !pendingImportToken;
                  el("importPreviewModal").classList.remove("hidden");
                }

                function closeImportPreview() {
                  pendingImportToken = null;
                  el("importPreviewModal").classList.add("hidden");
                }

                function importPreviewResult(result) {
                  if (!result || !result.ok) {
                    el("message").textContent = (result && result.message) || "가져오기 미리보기 생성 실패";
                    return;
                  }
                  renderImportPreview(result.preview || {});
                }

                function importApplyResult(result) {
                  if (!result || !result.ok) {
                    el("message").textContent = (result && result.message) || "Excel 전체 교체 실패";
                    return;
                  }
                  closeImportPreview();
                  init(result.payload || latestPayload);
                  showSettingsPage("catalog");
                  el("message").textContent = result.message || "Excel 전체 교체 완료";
                }

                function workbookSaveResult(result) {
                  if (!result || result.canceled) return;
                  el("message").textContent = result.message || (result.ok ? "Excel 저장 완료" : "Excel 저장 실패");
                }

                function init(payload) {
                  latestPayload = payload || {};
                  buildFloorNameFields();
                  renderFloorNames(payload.floor_names || {});
                  el("theme").value = payload.theme === "dark" || payload.theme === "light" ? payload.theme : resolvedTheme("system");
                  applyTheme(el("theme").value);
                  syncThemeChoice(el("theme").value);
                  el("movementFloorOrder").value = payload.movement_floor_order === "descending" ? "descending" : "ascending";
                  el("rootGroupName").value = payload.root_group_name || "모델링";
                  el("rmRootGroupName").value = payload.rm_root_group_name || "RM";
                  el("lobbyEnabled").checked = payload.lobby_enabled === true;
                  el("roofEnabled").checked = payload.roof_enabled === true;
                  syncSpecialNameVisibility();
                  renderMovementFloorOrderExample();
                  renderCatalog(payload);
                  if (payload.rule_error) el("message").textContent = payload.rule_error;
                  el("groundCount").value = payload.ground_count === undefined ? 1 : payload.ground_count;
                  el("basementCount").value = payload.basement_count === undefined ? 0 : payload.basement_count;
                  const floors = generatedFloors();
                  renderFloorInputs(floors, payload.floor || floors[0] || "F01");
                }

                function readPayload() {
                  const groundCount = countValue("groundCount", 1);
                  const basementCount = countValue("basementCount", 0);
                  const floors = normalizeFloors(generatedFloors(groundCount, basementCount));
                  setDefaultFloorOptions(el("floor").value);
                  return {
                    theme: el("theme").value,
                    root_group_name: el("rootGroupName").value.trim() || "모델링",
                    rm_root_group_name: el("rmRootGroupName").value.trim() || "RM",
                    floor_names: readFloorNames(),
                    lobby_enabled: el("lobbyEnabled").checked,
                    roof_enabled: el("roofEnabled").checked,
                    floor: floors.includes(el("floor").value) ? el("floor").value : floors[0],
                    ground_count: groundCount,
                    basement_count: basementCount,
                    movement_floor_order: el("movementFloorOrder").value
                  };
                }

                function saveSettings() {
                  const payload = readPayload();
                  if (payload.ground_count === 0 && payload.basement_count === 0 && !payload.lobby_enabled && !payload.roof_enabled) {
                    el("message").textContent = "층을 최소 하나 이상 설정하세요.";
                    return;
                  }
                  if (payload.ground_count + Number(payload.lobby_enabled) + Number(payload.roof_enabled) > 99) {
                    el("message").textContent = "지상·로비·옥상층을 합쳐 최대 99층까지 설정할 수 있습니다.";
                    return;
                  }
                  const sketchup = bridge();
                  if (sketchup) sketchup.saveSettings(JSON.stringify(payload));
                }

                function saveResult(result) {
                  if (!result.ok) {
                    el("message").textContent = result.message || "저장 실패";
                    return;
                  }

                  const floors = result.payload && result.payload.floors ? result.payload.floors : [];
                  el("message").textContent = floors.length > 0 ? "저장 완료: " + floors.join(", ") : "저장 완료";
                }

                function normalizeResult(result) {
                  el("message").textContent = result.message || "";
                }

                function organizeFoldersResult(result) {
                  el("message").textContent = result.message || "";
                }

                function toggleSection(managerId, toggleId) {
                  const manager = el(managerId);
                  const expanded = manager.classList.toggle("collapsed") === false;
                  el(toggleId).setAttribute("aria-expanded", String(expanded));
                }

                function notifySettingsPage(page, title) {
                  if (window.parent === window || !window.parent.TagApplier || !window.parent.TagApplier.settingsPageChanged) return;
                  window.parent.TagApplier.settingsPageChanged(page, title);
                }

                function showSettingsHome() {
                  document.body.classList.remove("settings-page-open", "settings-page-group", "settings-page-catalog", "settings-page-floor");
                  window.scrollTo(0, 0);
                  notifySettingsPage(null, "설정");
                }

                function showSettingsPage(page) {
                  const manager = page === "catalog" ? el("catalogManager") : (page === "floor" ? el("floorManager") : null);
                  const toggle = page === "catalog" ? el("catalogToggle") : (page === "floor" ? el("floorToggle") : null);
                  const titles = { group: "그룹명 설정", floor: "층 설정", catalog: "TAG 관리" };
                  document.body.classList.remove("settings-page-group", "settings-page-catalog", "settings-page-floor");
                  document.body.classList.add("settings-page-open", `settings-page-${page}`);
                  if (manager && toggle) {
                    manager.classList.remove("collapsed");
                    toggle.setAttribute("aria-expanded", "true");
                  }
                  window.scrollTo(0, 0);
                  notifySettingsPage(page, titles[page] || "설정");
                }

                document.addEventListener("DOMContentLoaded", () => {
                  document.body.classList.toggle("embedded-settings", window.parent !== window);
                  buildFloorNameFields();
                  el("openGroupSettings").addEventListener("click", () => showSettingsPage("group"));
                  el("openCatalogSettings").addEventListener("click", () => showSettingsPage("catalog"));
                  el("openFloorSettings").addEventListener("click", () => showSettingsPage("floor"));
                  el("catalogToggle").addEventListener("click", () => toggleSection("catalogManager", "catalogToggle"));
                  el("floorToggle").addEventListener("click", () => toggleSection("floorManager", "floorToggle"));
                  el("catalogFilterDivision").addEventListener("change", () => {
                    el("catalogFilterMajor").value = "";
                    renderCatalogFilters();
                    renderCatalogList();
                  });
                  el("catalogFilterMajor").addEventListener("change", renderCatalogList);
                  el("catalogFilterText").addEventListener("input", renderCatalogList);
                  el("groundCount").addEventListener("input", rebuildFloors);
                  el("groundCount").addEventListener("change", rebuildFloors);
                  el("basementCount").addEventListener("input", rebuildFloors);
                  el("basementCount").addEventListener("change", rebuildFloors);
                  el("lobbyEnabled").addEventListener("change", () => {
                    syncSpecialNameVisibility();
                    rebuildFloors();
                  });
                  el("roofEnabled").addEventListener("change", () => {
                    syncSpecialNameVisibility();
                    rebuildFloors();
                  });
                  el("floorNameSettings").addEventListener("click", (event) => {
                    const row = event.target.closest(".floor-name-row");
                    if (!row) return;
                    if (event.target.classList.contains("floor-name-add")) changeFloorName(row, "add");
                    if (event.target.classList.contains("floor-name-remove")) changeFloorName(row, "remove");
                  });
                  el("floorNameSettings").addEventListener("keydown", (event) => {
                    if (event.key === "Enter" && event.target.closest(".floor-name-add-line")) {
                      event.preventDefault();
                      changeFloorName(event.target.closest(".floor-name-row"), "add");
                    }
                  });
                  el("floorNameSettings").addEventListener("change", rebuildFloors);
                  el("movementFloorOrder").addEventListener("change", renderMovementFloorOrderExample);
                  document.querySelectorAll("[data-theme]").forEach((button) => {
                    button.addEventListener("click", () => {
                      el("theme").value = button.dataset.theme;
                      applyTheme(el("theme").value);
                      syncThemeChoice(el("theme").value);
                    });
                  });
                  el("normalizeExistingTags").addEventListener("click", () => {
                    const sketchup = bridge();
                    if (sketchup) sketchup.normalizeExistingTags();
                  });
                  el("organizeTagFolders").addEventListener("click", () => {
                    const sketchup = bridge();
                    if (sketchup) sketchup.organizeTagFolders();
                  });
                  el("exportCatalogTemplate").addEventListener("click", () => {
                    requestWorkbookSave("TAG_Applier_빈_템플릿.xlsx", []);
                  });
                  el("exportCatalogWorkbook").addEventListener("click", () => {
                    requestWorkbookSave("TAG_Applier_객체코드표.xlsx", effectiveCatalogCategories());
                  });
                  el("importCatalogWorkbook").addEventListener("click", () => {
                    el("catalogWorkbookInput").value = "";
                    el("catalogWorkbookInput").click();
                  });
                  el("catalogWorkbookInput").addEventListener("change", (event) => previewTemplateWorkbook(event.target.files[0]));
                  el("importPreviewList").addEventListener("wheel", (event) => {
                    if (!event.deltaY) return;
                    event.preventDefault();
                    const deltaUnit = event.deltaMode === WheelEvent.DOM_DELTA_LINE
                      ? 16
                      : (event.deltaMode === WheelEvent.DOM_DELTA_PAGE ? event.currentTarget.clientHeight : 1);
                    event.currentTarget.scrollTop += event.deltaY * deltaUnit * 0.6;
                  }, { passive: false });
                  el("cancelImportPreview").addEventListener("click", closeImportPreview);
                  el("importPreviewModal").addEventListener("click", (event) => {
                    if (event.target === el("importPreviewModal")) closeImportPreview();
                  });
                  el("applyCatalogImport").addEventListener("click", () => {
                    const sketchup = bridge();
                    if (pendingImportToken && sketchup) {
                      el("applyCatalogImport").disabled = true;
                      sketchup.applyCatalogImport(JSON.stringify({ token: pendingImportToken }));
                    }
                  });
                  el("cancelCategoryModal").addEventListener("click", closeCategoryModal);
                  el("categoryModal").addEventListener("click", (event) => {
                    if (event.target === el("categoryModal")) closeCategoryModal();
                  });
                  document.addEventListener("keydown", (event) => {
                    if (event.key !== "Escape") return;
                    if (!el("importPreviewModal").classList.contains("hidden")) {
                      closeImportPreview();
                    } else if (!el("categoryModal").classList.contains("hidden")) {
                      closeCategoryModal();
                    } else if (document.body.classList.contains("settings-page-open")) {
                      showSettingsHome();
                    } else if (window.parent !== window && window.parent.TagApplier && window.parent.TagApplier.closeSettingsModal) {
                      window.parent.TagApplier.closeSettingsModal();
                    }
                  });
                  el("saveCategoryModal").addEventListener("click", () => {
                    const payload = readCategoryPayload();
                    if (!payload.division || !payload.major_category || !payload.major_code || !payload.minor_category || !payload.minor_code) {
                      el("message").textContent = "구분, 대분류/코드, 중분류/코드를 모두 입력하세요.";
                      return;
                    }
                    closeCategoryModal();
                    const sketchup = bridge();
                    if (sketchup) sketchup.saveUserCategory(JSON.stringify(payload));
                  });
                  el("save").addEventListener("click", saveSettings);
                  const sketchup = bridge();
                  if (sketchup) {
                    if (window.parent !== window && sketchup.settingsReady) sketchup.settingsReady();
                    else if (sketchup.ready) sketchup.ready();
                  }
                });

                return {
                  init,
                  saveResult,
                  normalizeResult,
                  organizeFoldersResult,
                  catalogResult,
                  importPreviewResult,
                  importApplyResult,
                  workbookSaveResult,
                  showSettingsHome,
                  saveSettings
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
