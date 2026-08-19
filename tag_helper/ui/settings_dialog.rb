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
            dialog_title: 'TAG Applier Settings',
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
        dlg.add_action_callback('saveUserDivision') do |_context, json|
          result = @app.save_user_division(JSON.parse(json))
          execute("window.TagApplierSettings.catalogResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('deleteUserDivision') do |_context, json|
          result = @app.delete_user_division(JSON.parse(json))
          execute("window.TagApplierSettings.catalogResult(#{JSON.generate(result)})")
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
                --border: #b8c2ce;
                --border-focus: #6366f1;
                --text: #0f172a;
                --muted: #64748b;
                --primary: #6366f1;
                --primary-dark: #4f46e5;
                --primary-light: #eef2ff;
                --surface: #f8fafc;
                --surface-card: #ffffff;
                --success: #10b981;
                --radius: 6px;
              }
              body.theme-dark {
                color-scheme: dark;
                --border: #30363d;
                --border-focus: #58a6ff;
                --text: #c9d1d9;
                --muted: #8b949e;
                --primary: #58a6ff;
                --primary-dark: #1f6feb;
                --primary-light: #0d419d;
                --surface: #0d1117;
                --surface-card: #161b22;
                --success: #3fb950;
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
                background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='12' height='12' viewBox='0 0 24 24' fill='none' stroke='%2364748b' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpolyline points='6 9 12 15 18 9'%3E%3C/polyline%3E%3C/svg%3E");
                background-repeat: no-repeat;
                background-position: right 10px center;
                padding-right: 28px;
              }
              select:focus, input:focus {
                outline: none;
                border-color: var(--border-focus);
              }
              .counts {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 10px;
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
              .catalog-toolbar {
                display: grid;
                grid-template-columns: 1fr auto 1fr auto;
                gap: 8px;
                align-items: end;
                margin-bottom: 10px;
              }
              .catalog-form {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 8px;
                margin-bottom: 10px;
              }
              .catalog-form .wide { grid-column: 1 / -1; }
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
              #catalogBody > .catalog-toolbar,
              #catalogBody > .catalog-form,
              #catalogBody > .catalog-actions {
                display: none;
              }
              .catalog-footer {
                display: flex;
                justify-content: flex-end;
                margin-top: 10px;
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
              .spreadsheet-heading span,
              .original-converter-copy span {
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
              .catalog-data-mode.replaced {
                border-color: var(--primary);
                color: var(--primary);
                background: var(--primary-light);
              }
              .import-mode-field {
                display: grid;
                grid-template-columns: 94px minmax(0, 1fr);
                gap: 4px 10px;
                align-items: center;
                margin-bottom: 10px;
              }
              .import-mode-field label { margin: 0; }
              .import-mode-field .hint {
                grid-column: 2;
                margin: 0;
              }
              .spreadsheet-actions {
                display: grid;
                grid-template-columns: repeat(3, minmax(0, 1fr));
                gap: 6px;
              }
              .spreadsheet-actions button,
              .original-converter button {
                width: 100%;
                min-width: 0;
                min-height: 34px;
                padding: 7px 8px;
                font-size: 11px;
              }
              .original-converter {
                display: grid;
                grid-template-columns: minmax(0, 1fr) auto;
                gap: 12px;
                align-items: center;
                margin-top: 10px;
                padding-top: 10px;
                border-top: 1px solid var(--border);
              }
              .original-converter-copy strong {
                display: block;
                margin-bottom: 2px;
                font-size: 11px;
              }
              .catalog-actions {
                display: flex;
                justify-content: flex-end;
                gap: 8px;
                margin-bottom: 10px;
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
              .catalog-buttons button,
              .catalog-toolbar button,
              .catalog-actions button {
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
                grid-template-columns: repeat(5, minmax(0, 1fr));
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
              .import-status.delete { background: #fff7ed; color: #c2410c; }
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
              #movementFloorOrderField,
              #normalizeExistingTagsField,
              .section-divider { display: none; }
              body.settings-page-open > .field,
              body.settings-page-open > .settings-navigation,
              body.settings-page-open > .section-divider {
                display: none;
              }
              body.settings-page-catalog > #catalogManager,
              body.settings-page-catalog > #normalizeExistingTagsField,
              body.settings-page-group > #groupNameSettings,
              body.settings-page-floor > #floorManager,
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
              body.embedded-settings > .actions { display: none; }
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
                <div class="floor-format-fields">
                  <div class="field">
                    <label for="modelingGroundFloorFormat">지상층 이름 형식</label>
                    <select id="modelingGroundFloorFormat" data-floor-format="ground"></select>
                    <div id="modelingGroundFloorFormatExample" class="floor-format-example"></div>
                  </div>
                  <div class="field">
                    <label for="modelingBasementFloorFormat">지하층 이름 형식</label>
                    <select id="modelingBasementFloorFormat" data-floor-format="basement"></select>
                    <div id="modelingBasementFloorFormatExample" class="floor-format-example"></div>
                  </div>
                </div>
                <div class="suffix-control">
                  <label class="suffix-check" for="modelingFloorSuffixEnabled">
                    <input id="modelingFloorSuffixEnabled" type="checkbox">
                    <span>접미사 사용</span>
                  </label>
                  <input id="modelingFloorSuffix" class="suffix-input" type="text" maxlength="24" autocomplete="off" placeholder="예:  MD">
                </div>
              </section>
              <section class="group-name-panel">
                <h3>RM</h3>
                <div class="field">
                  <label for="rmRootGroupName">그룹 이름</label>
                  <input id="rmRootGroupName" type="text" autocomplete="off">
                </div>
                <div class="floor-format-fields">
                  <div class="field">
                    <label for="rmGroundFloorFormat">지상층 이름 형식</label>
                    <select id="rmGroundFloorFormat" data-floor-format="ground"></select>
                    <div id="rmGroundFloorFormatExample" class="floor-format-example"></div>
                  </div>
                  <div class="field">
                    <label for="rmBasementFloorFormat">지하층 이름 형식</label>
                    <select id="rmBasementFloorFormat" data-floor-format="basement"></select>
                    <div id="rmBasementFloorFormatExample" class="floor-format-example"></div>
                  </div>
                </div>
                <div class="suffix-control">
                  <label class="suffix-check" for="rmFloorSuffixEnabled">
                    <input id="rmFloorSuffixEnabled" type="checkbox">
                    <span>접미사 사용</span>
                  </label>
                  <input id="rmFloorSuffix" class="suffix-input" type="text" maxlength="24" autocomplete="off" placeholder="예:  RM">
                </div>
              </section>
            </div>
            <div class="settings-navigation" aria-label="상세 설정">
              <button id="openGroupSettings" class="settings-navigation-button" type="button">
                <strong>그룹명 설정</strong>
                <span>모델링·RM 그룹과 각각의 층 이름을 설정합니다.</span>
              </button>
              <button id="openFloorSettings" class="settings-navigation-button" type="button">
                <strong>층 설정</strong>
                <span>층 목록, 기본 층과 층 범위 순서를 설정합니다.</span>
              </button>
              <button id="openCatalogSettings" class="settings-navigation-button" type="button">
                <strong>TAG 관리</strong>
                <span>사용자 구분과 중분류를 추가·수정·삭제합니다.</span>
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
                      <span>Extension 전용 형식으로 내보내거나, 편집한 파일을 기존 데이터에 병합합니다.</span>
                    </div>
                    <span id="catalogDataMode" class="catalog-data-mode">기본 데이터 사용</span>
                  </div>
                  <div class="import-mode-field">
                    <label for="catalogImportMode">가져오기 방식</label>
                    <select id="catalogImportMode">
                      <option value="merge">기존 데이터와 병합</option>
                      <option value="replace">Excel 내용으로 전체 교체</option>
                    </select>
                    <div id="catalogImportModeHint" class="hint">Excel에 없는 기존 분류는 유지합니다.</div>
                  </div>
                  <div class="spreadsheet-actions">
                    <button id="exportCatalogTemplate" class="secondary" type="button">빈 템플릿</button>
                    <button id="exportCatalogWorkbook" class="secondary" type="button">현재 목록 내보내기</button>
                    <button id="importCatalogWorkbook" type="button">Excel 가져오기</button>
                  </div>
                  <div class="original-converter">
                    <div class="original-converter-copy">
                      <strong>원본 객체코드표</strong>
                      <span>기존 배포 형식의 3D 객체코드 시트를 변환해 미리봅니다. 원본 형식은 안전하게 병합만 지원합니다.</span>
                    </div>
                    <button id="convertOriginalWorkbook" class="secondary" type="button">원본 형식 변환</button>
                  </div>
                  <input id="catalogWorkbookInput" type="file" accept=".xlsx,.xlsm" hidden>
                  <input id="originalWorkbookInput" type="file" accept=".xlsx,.xlsm" hidden>
                </div>
                <div class="catalog-toolbar">
                  <input id="userDivisionName" type="text" placeholder="새 구분">
                  <button id="addUserDivision" class="secondary" type="button">구분 추가</button>
                  <select id="deleteUserDivisionSelect"></select>
                  <button id="deleteUserDivision" class="secondary" type="button">구분 삭제</button>
                </div>
                <div class="catalog-form">
                  <div>
                    <label for="categoryDivision">구분</label>
                    <select id="categoryDivision"></select>
                  </div>
                  <div>
                    <label for="majorCategoryName">대분류</label>
                    <input id="majorCategoryName" type="text" placeholder="예: 방재시설">
                    <div class="hint">Apply 화면의 대분류 목록에 표시되는 이름</div>
                  </div>
                  <div>
                    <label for="majorCategoryCode">대분류 코드</label>
                    <input id="majorCategoryCode" type="text" placeholder="예: FF, IP, MV">
                    <div class="hint">TAG 이름의 첫 코드: F01F01_FF_FC_01</div>
                  </div>
                  <div>
                    <label for="minorCategoryName">중분류</label>
                    <input id="minorCategoryName" type="text" placeholder="예: 소화전">
                    <div class="hint">Apply 화면의 중분류 버튼/후보 이름</div>
                  </div>
                  <div>
                    <label for="minorCategoryCode">중분류 코드</label>
                    <input id="minorCategoryCode" type="text" placeholder="예: FC_01, RM_01, WL">
                    <div class="hint">TAG 이름의 두 번째 코드 또는 시설구분 코드</div>
                  </div>
                  <div class="boolean-options">
                    <div class="boolean-options-title">옵션</div>
                    <label class="checkbox-row">
                      <input id="editableFacilitySuffix" type="checkbox">
                      <span class="check-box"></span>
                      <span>시설구분 번호 편집</span>
                    </label>
                    <label class="checkbox-row">
                      <input id="firePoiTarget" type="checkbox">
                      <span class="check-box"></span>
                      <span>소방 POI 조사대상</span>
                    </label>
                  </div>
                  <div class="wide">
                    <label for="categoryRemarks">비고</label>
                    <input id="categoryRemarks" type="text" placeholder="여러 비고는 쉼표로 구분">
                  </div>
                </div>
                <div class="catalog-actions">
                  <button id="clearCategoryForm" class="secondary" type="button">새 항목</button>
                  <button id="saveUserCategory" type="button">분류 저장</button>
                </div>
                <div class="catalog-filter">
                  <select id="catalogFilterDivision"></select>
                  <select id="catalogFilterMajor"></select>
                  <input id="catalogFilterText" type="search" placeholder="검색: 중분류, 코드, 비고">
                </div>
                <div id="catalogList" class="catalog-list"></div>
                <div class="catalog-footer">
                  <button id="addCategory" type="button">추가</button>
                </div>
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
                  </div>
                </div>
                <div class="field">
                  <label>층 목록 미리보기</label>
                  <div id="floorPreview" class="floor-preview"></div>
                </div>
                <div class="field">
                  <label for="floor">기본 층</label>
                  <select id="floor"></select>
                </div>
              </div>
            </div>
            <div id="normalizeExistingTagsField" class="field">
              <button id="normalizeExistingTags" class="secondary" type="button">기존 TAG 일괄 수정</button>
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
                  <button id="applyCatalogImport" type="button" disabled>병합 적용</button>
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
                let catalogAdmin = { categories: [], user_divisions: [] };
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
                const headerAliases = {
                  division: ["구분", "division"],
                  major_category: ["대분류", "major_category"],
                  major_code: ["대분류 코드", "대분류코드", "major_code"],
                  minor_category: ["중분류", "minor_category"],
                  minor_code: ["중분류 코드", "중분류코드", "minor_code"],
                  floor_scope: ["층 방식", "층방식", "floor_scope"],
                  editable_facility_code_suffix: ["시설번호 편집", "시설번호편집", "editable_facility_code_suffix"],
                  fire_poi: ["소방 POI", "소방poi", "fire_poi"],
                  remarks: ["비고", "remarks"]
                };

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

                function populateFloorFormatSelects() {
                  const formats = {
                    ground: ["지상0층", "지상00층", "F0", "F00", "0F", "00F"],
                    basement: ["지하0층", "지하00층", "B0", "B00", "0B", "00B"]
                  };
                  document.querySelectorAll("[data-floor-format]").forEach((select) => {
                    if (select.options.length > 0) return;
                    formats[select.dataset.floorFormat].forEach((format) => {
                      const option = document.createElement("option");
                      option.value = format;
                      option.textContent = format;
                      select.appendChild(option);
                    });
                  });
                }

                function setFloorFormatValue(id, value, fallback) {
                  const select = el(id);
                  const nextValue = Array.from(select.options).some((option) => option.value === value) ? value : fallback;
                  select.value = nextValue;
                }

                function formattedFloorName(format, index) {
                  const value = String(format || "").trim();
                  if (value.includes("{n}")) return value.replace("{n}", String(index));
                  const match = value.match(/\d+/);
                  if (!match) return "";
                  return value.replace(/\d+/, String(index).padStart(match[0].length, "0"));
                }

                function renderFloorFormatExample(inputId, exampleId) {
                  const preview = el(exampleId);
                  const scope = inputId.startsWith("modeling") ? "modeling" : "rm";
                  const suffix = el(`${scope}FloorSuffixEnabled`).checked ? el(`${scope}FloorSuffix`).value : "";
                  const first = formattedFloorName(el(inputId).value, 1) + suffix;
                  const second = formattedFloorName(el(inputId).value, 2) + suffix;
                  preview.textContent = `예시 · ${first}  /  ${second}`;
                }

                function renderFloorFormatExamples() {
                  [
                    ["modelingGroundFloorFormat", "modelingGroundFloorFormatExample"],
                    ["modelingBasementFloorFormat", "modelingBasementFloorFormatExample"],
                    ["rmGroundFloorFormat", "rmGroundFloorFormatExample"],
                    ["rmBasementFloorFormat", "rmBasementFloorFormatExample"]
                  ].forEach(([inputId, exampleId]) => renderFloorFormatExample(inputId, exampleId));
                }

                function syncFloorSuffixControl(scope) {
                  const enabled = el(`${scope}FloorSuffixEnabled`).checked;
                  el(`${scope}FloorSuffix`).disabled = !enabled;
                  renderFloorFormatExamples();
                }

                function renderMovementFloorOrderExample() {
                  el("movementFloorOrderExample").textContent = el("movementFloorOrder").value === "descending"
                    ? "F02F01_MV_RC_02"
                    : "F01F02_MV_RC_02";
                }

                function generatedFloors(groundCount = countValue("groundCount", 1), basementCount = countValue("basementCount", 0)) {
                  const floors = [];
                  for (let i = groundCount; i >= 1; i -= 1) floors.push(defaultFloorName("F", i));
                  for (let i = 1; i <= basementCount; i += 1) floors.push(defaultFloorName("B", i));
                  return floors.length > 0 ? floors : ["F01"];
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
                    option.textContent = floor;
                    option.selected = floor === selected;
                    select.appendChild(option);
                  });
                  if (!floors.includes(select.value)) select.value = floors[0] || "F01";
                }

                function renderFloorInputs(floors, selectedFloor) {
                  el("floorPreview").textContent = floors.join(", ");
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
                  return [category.division, category.major_code, category.minor_category].map((value) => String(value || "").trim()).join("\\u0000");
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
                    ["TAG Applier 객체코드표", "Extension 전용 XLSX 형식 v1"],
                    ["사용 방법", "객체코드 시트에서 행을 추가·수정한 뒤 TAG 관리 > Excel 가져오기를 사용하세요."],
                    ["병합 기준", "구분 + 대분류 코드 + 중분류 이름이 같으면 수정, 다르면 추가됩니다. 기존 행은 삭제되지 않습니다."],
                    ["필수 열", "구분, 대분류, 대분류 코드, 중분류, 중분류 코드, 층 방식"],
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
                  workbook.Props = { Title: "TAG Applier 객체코드표", Subject: "Extension 전용 객체코드 데이터" };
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

                function normalizedHeader(value) {
                  return String(value || "").trim().toLowerCase().replace(/\\s+/g, " ");
                }

                function findHeaderIndex(header, aliases) {
                  const normalizedAliases = aliases.map(normalizedHeader);
                  return header.findIndex((value) => normalizedAliases.includes(normalizedHeader(value)));
                }

                function templateRowsFromSheet(sheet) {
                  const matrix = XLSX.utils.sheet_to_json(sheet, { header: 1, defval: "", raw: false });
                  const requiredKeys = ["division", "major_category", "major_code", "minor_category", "minor_code", "floor_scope"];
                  let headerRowIndex = -1;
                  let indexes = {};
                  matrix.slice(0, 10).some((row, rowIndex) => {
                    const candidate = {};
                    catalogColumns.forEach((column) => {
                      candidate[column.key] = findHeaderIndex(row, headerAliases[column.key]);
                    });
                    if (requiredKeys.every((key) => candidate[key] >= 0)) {
                      headerRowIndex = rowIndex;
                      indexes = candidate;
                      return true;
                    }
                    return false;
                  });
                  if (headerRowIndex < 0) throw new Error("Extension 전용 객체코드 헤더를 찾지 못했습니다. 빈 템플릿을 내려받아 형식을 확인하세요.");

                  return matrix.slice(headerRowIndex + 1).map((row, index) => {
                    const item = { source_row: headerRowIndex + index + 2 };
                    catalogColumns.forEach((column) => {
                      item[column.key] = indexes[column.key] >= 0 ? row[indexes[column.key]] : "";
                    });
                    return item;
                  }).filter((row) => [row.division, row.major_category, row.major_code, row.minor_category, row.minor_code].some((value) => String(value || "").trim()));
                }

                function normalizeOriginalText(value) {
                  return String(value || "").replace(/\\r?\\n/g, " ").replace(/\\s+/g, " ").trim();
                }

                function cleanOriginalLabel(value) {
                  return normalizeOriginalText(value).replace(/\\s*\\([A-Za-z][A-Za-z .-]*\\)\\s*/g, " ").replace(/\\s+/g, " ").trim();
                }

                function normalizedOriginalCode(value) {
                  const text = String(value || "").trim().toUpperCase();
                  return /^\\d+$/.test(text) ? text.padStart(2, "0") : text;
                }

                function originalRowsFromWorkbook(workbook) {
                  const sheetName = workbook.SheetNames.find((name) => name.includes("3D 객체코드")) || workbook.SheetNames[1] || workbook.SheetNames[0];
                  const matrix = XLSX.utils.sheet_to_json(workbook.Sheets[sheetName], { header: 1, defval: "", raw: false });
                  const current = new Map(effectiveCatalogCategories().map((category) => [categoryKey(category), category]));
                  const currentByCode = new Map(effectiveCatalogCategories().map((category) => [
                    [category.division, category.major_code, category.minor_code].map((value) => String(value || "").trim()).join("\\u0000"),
                    category
                  ]));
                  const rows = [];
                  let division = "";
                  let majorCategory = "";

                  matrix.slice(2).forEach((source, index) => {
                    const nextDivision = cleanOriginalLabel(source[0]);
                    const nextMajorCategory = cleanOriginalLabel(source[1]);
                    if (nextDivision) {
                      division = nextDivision;
                      majorCategory = nextMajorCategory || nextDivision;
                    } else if (nextMajorCategory) {
                      majorCategory = nextMajorCategory;
                    }
                    const minorCategory = normalizeOriginalText(source[2]);
                    const majorCode = normalizedOriginalCode(source[4]);
                    const structureCode = normalizedOriginalCode(source[5]);
                    const facilityCode = normalizedOriginalCode(source[6]);
                    if (!minorCategory && !majorCode && !structureCode && !facilityCode) return;

                    const minorCode = facilityCode && facilityCode !== "-" ? `${structureCode}_${facilityCode}` : structureCode;
                    const lookupKey = categoryKey({ division, major_code: majorCode, minor_category: minorCategory });
                    const codeKey = [division, majorCode, minorCode].join("\\u0000");
                    const existing = current.get(lookupKey) || currentByCode.get(codeKey);
                    const warnings = [];
                    if (!existing) warnings.push("원본에 없는 Extension 옵션은 기본값으로 추론했습니다.");
                    if (existing && existing.minor_category !== minorCategory) {
                      warnings.push(`원본 이름 '${minorCategory}' 대신 현재 Extension 이름 '${existing.minor_category}'을 유지합니다.`);
                    }
                    rows.push({
                      source_row: index + 3,
                      division,
                      major_category: majorCategory,
                      major_code: majorCode,
                      minor_category: existing ? existing.minor_category : minorCategory,
                      minor_code: minorCode,
                      floor_scope: existing ? (existing.floor_scope || "single") : (majorCode === "MV" ? "span" : "single"),
                      editable_facility_code_suffix: existing ? existing.editable_facility_code_suffix === true : false,
                      fire_poi: existing ? existing.fire_poi === true : false,
                      remarks: existing ? (existing.remarks || []) : String(source[7] || ""),
                      warnings
                    });
                  });
                  if (rows.length === 0) throw new Error("원본 형식에서 변환할 3D 객체코드 행을 찾지 못했습니다.");
                  return { rows, sheetName };
                }

                async function readWorkbook(file) {
                  if (!file) return null;
                  const bytes = await file.arrayBuffer();
                  return XLSX.read(bytes, { type: "array", cellDates: false });
                }

                async function previewTemplateWorkbook(file) {
                  try {
                    const workbook = await readWorkbook(file);
                    const sheetName = workbook.SheetNames.includes("객체코드") ? "객체코드" : workbook.SheetNames[0];
                    const rows = templateRowsFromSheet(workbook.Sheets[sheetName]);
                    const sketchup = bridge();
                    if (sketchup) sketchup.previewCatalogImport(JSON.stringify({
                      source: "template",
                      filename: file.name,
                      mode: el("catalogImportMode").value,
                      rows
                    }));
                  } catch (error) {
                    el("message").textContent = `Excel 읽기 실패: ${error.message || error}`;
                  }
                }

                async function previewOriginalWorkbook(file) {
                  try {
                    const workbook = await readWorkbook(file);
                    const converted = originalRowsFromWorkbook(workbook);
                    const sketchup = bridge();
                    if (sketchup) sketchup.previewCatalogImport(JSON.stringify({
                      source: "original",
                      filename: `${file.name} · ${converted.sheetName}`,
                      mode: "merge",
                      rows: converted.rows
                    }));
                  } catch (error) {
                    el("message").textContent = `원본 형식 변환 실패: ${error.message || error}`;
                  }
                }

                function renderCatalog(payload) {
                  latestPayload = payload || latestPayload || {};
                  catalogAdmin = latestPayload.catalog_admin || { categories: [], user_divisions: [] };
                  const replaced = catalogAdmin.replace_base === true;
                  el("catalogDataMode").textContent = replaced ? "Excel 전체 교체 사용 중" : "기본 데이터 사용";
                  el("catalogDataMode").classList.toggle("replaced", replaced);
                  const divisions = latestPayload.available_divisions || ["지하철", "공공시설건물"];
                  setSelectOptions(el("categoryDivision"), divisions, el("categoryDivision").value || latestPayload.division || divisions[0]);
                  setSelectOptions(el("deleteUserDivisionSelect"), catalogAdmin.user_divisions || [], "");
                  el("deleteUserDivision").disabled = (catalogAdmin.user_divisions || []).length === 0;
                  renderCatalogFilters();
                  renderCatalogList();
                }

                function syncImportModeHint() {
                  const replace = el("catalogImportMode").value === "replace";
                  el("catalogImportModeHint").textContent = replace
                    ? "Excel에 없는 모든 기존 분류도 제거합니다. 적용 전에 현재 사용자 데이터가 자동 백업됩니다."
                    : "Excel에 없는 기존 분류는 유지합니다.";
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
                  const majors = ["", ...Array.from(new Set(majorSource.map((category) => category.major_code || "").filter(Boolean)))];
                  setSelectOptions(el("catalogFilterMajor"), majors, currentMajor);
                  el("catalogFilterMajor").options[0].textContent = "전체 대분류";
                  Array.from(el("catalogFilterMajor").options).forEach((option) => {
                    if (!option.value) return;
                    const category = majorSource.find((item) => item.major_code === option.value);
                    if (category) option.textContent = `${category.major_category || ""} (${category.major_code || ""})`;
                  });
                }

                function filteredCatalogCategories() {
                  const selectedDivision = el("catalogFilterDivision").value;
                  const selectedMajor = el("catalogFilterMajor").value;
                  const keyword = el("catalogFilterText").value.trim().toLowerCase();
                  return (catalogAdmin.categories || []).filter((category) => {
                    if (selectedDivision && category.division !== selectedDivision) return false;
                    if (selectedMajor && category.major_code !== selectedMajor) return false;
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
                  const baseCategories = categories.filter((category) => category.source === "base");
                  const userCategories = categories.filter((category) => category.source !== "base");

                  appendCatalogGroup(list, "기본 분류", baseCategories);
                  appendCatalogGroup(list, "사용자 추가 분류", userCategories);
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
                    source.textContent = category.source === "base" ? "base" : "user";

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

                function addCategory() {
                  openCategoryModal("분류 추가", {});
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
                  const sourceLabel = preview.source === "original" ? "원본 형식 변환" : "Extension 전용 형식";
                  const modeLabel = preview.mode === "replace" ? "전체 교체" : "병합";
                  el("importPreviewMeta").textContent = `${sourceLabel} · ${modeLabel} · ${preview.filename || "선택한 파일"}`;
                  const summary = preview.summary || {};
                  const summaryBox = el("importSummary");
                  summaryBox.innerHTML = "";
                  summaryBox.appendChild(summaryItem("추가", summary.add));
                  summaryBox.appendChild(summaryItem("수정", summary.update));
                  summaryBox.appendChild(summaryItem("변경 없음", summary.unchanged));
                  summaryBox.appendChild(summaryItem("삭제", summary.delete));
                  summaryBox.appendChild(summaryItem("오류", summary.error));

                  const list = el("importPreviewList");
                  list.innerHTML = "";
                  const labels = { add: "추가", update: "수정", unchanged: "동일", delete: "삭제", error: "오류" };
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
                    empty.textContent = "가져올 데이터 행이 없습니다.";
                    list.appendChild(empty);
                  }
                  const replacing = preview.mode === "replace";
                  el("importPreviewNote").textContent = replacing
                    ? "전체 교체를 적용하면 이 Excel에 없는 기존 분류는 제거되고, 기본 JSON 대신 Excel 데이터만 사용합니다. 현재 사용자 데이터 파일은 자동 백업됩니다."
                    : "병합은 기존 분류를 삭제하지 않습니다. 같은 구분·대분류 코드·중분류 이름은 수정하고, 나머지는 추가합니다.";
                  el("applyCatalogImport").textContent = replacing ? "전체 교체 적용" : "병합 적용";
                  el("applyCatalogImport").dataset.mode = preview.mode || "merge";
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
                    el("message").textContent = (result && result.message) || "Excel 병합 실패";
                    return;
                  }
                  closeImportPreview();
                  init(result.payload || latestPayload);
                  showSettingsPage("catalog");
                  el("message").textContent = result.message || "Excel 병합 완료";
                }

                function workbookSaveResult(result) {
                  if (!result || result.canceled) return;
                  el("message").textContent = result.message || (result.ok ? "Excel 저장 완료" : "Excel 저장 실패");
                }

                function init(payload) {
                  latestPayload = payload || {};
                  populateFloorFormatSelects();
                  el("theme").value = payload.theme === "dark" || payload.theme === "light" ? payload.theme : resolvedTheme("system");
                  applyTheme(el("theme").value);
                  syncThemeChoice(el("theme").value);
                  el("movementFloorOrder").value = payload.movement_floor_order === "descending" ? "descending" : "ascending";
                  el("rootGroupName").value = payload.root_group_name || "모델링";
                  el("rmRootGroupName").value = payload.rm_root_group_name || "RM";
                  setFloorFormatValue("modelingGroundFloorFormat", payload.modeling_ground_floor_format, "지상0층");
                  setFloorFormatValue("modelingBasementFloorFormat", payload.modeling_basement_floor_format, "지하0층");
                  setFloorFormatValue("rmGroundFloorFormat", payload.rm_ground_floor_format, "지상0층");
                  setFloorFormatValue("rmBasementFloorFormat", payload.rm_basement_floor_format, "지하0층");
                  el("modelingFloorSuffixEnabled").checked = payload.modeling_floor_suffix_enabled === true;
                  el("modelingFloorSuffix").value = payload.modeling_floor_suffix === undefined ? "" : payload.modeling_floor_suffix;
                  el("rmFloorSuffixEnabled").checked = payload.rm_floor_suffix_enabled !== false;
                  el("rmFloorSuffix").value = payload.rm_floor_suffix === undefined ? " RM" : payload.rm_floor_suffix;
                  syncFloorSuffixControl("modeling");
                  syncFloorSuffixControl("rm");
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
                    modeling_ground_floor_format: el("modelingGroundFloorFormat").value || "지상0층",
                    modeling_basement_floor_format: el("modelingBasementFloorFormat").value || "지하0층",
                    modeling_floor_suffix_enabled: el("modelingFloorSuffixEnabled").checked,
                    modeling_floor_suffix: el("modelingFloorSuffix").value,
                    rm_ground_floor_format: el("rmGroundFloorFormat").value || "지상0층",
                    rm_basement_floor_format: el("rmBasementFloorFormat").value || "지하0층",
                    rm_floor_suffix_enabled: el("rmFloorSuffixEnabled").checked,
                    rm_floor_suffix: el("rmFloorSuffix").value,
                    floor: floors.includes(el("floor").value) ? el("floor").value : floors[0],
                    ground_count: groundCount,
                    basement_count: basementCount,
                    movement_floor_order: el("movementFloorOrder").value
                  };
                }

                function saveSettings() {
                  const payload = readPayload();
                  if (payload.ground_count === 0 && payload.basement_count === 0) {
                    el("message").textContent = "지상층과 지하층 수가 모두 0일 수 없습니다.";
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
                  populateFloorFormatSelects();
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
                  [
                    ["modelingGroundFloorFormat", "modelingGroundFloorFormatExample"],
                    ["modelingBasementFloorFormat", "modelingBasementFloorFormatExample"],
                    ["rmGroundFloorFormat", "rmGroundFloorFormatExample"],
                    ["rmBasementFloorFormat", "rmBasementFloorFormatExample"]
                  ].forEach(([inputId, exampleId]) => {
                    el(inputId).addEventListener("change", () => renderFloorFormatExample(inputId, exampleId));
                  });
                  ["modeling", "rm"].forEach((scope) => {
                    el(`${scope}FloorSuffixEnabled`).addEventListener("change", () => syncFloorSuffixControl(scope));
                    el(`${scope}FloorSuffix`).addEventListener("input", renderFloorFormatExamples);
                  });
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
                  el("addUserDivision").addEventListener("click", () => {
                    const division = el("userDivisionName").value.trim();
                    if (!division) {
                      el("message").textContent = "추가할 구분 이름을 입력하세요.";
                      return;
                    }
                    const sketchup = bridge();
                    if (sketchup) sketchup.saveUserDivision(JSON.stringify({ division }));
                  });
                  el("deleteUserDivision").addEventListener("click", () => {
                    const division = el("deleteUserDivisionSelect").value;
                    const sketchup = bridge();
                    if (division && sketchup) sketchup.deleteUserDivision(JSON.stringify({ division }));
                  });
                  el("addCategory").addEventListener("click", addCategory);
                  el("exportCatalogTemplate").addEventListener("click", () => {
                    requestWorkbookSave("TAG_Applier_빈_템플릿.xlsx", []);
                  });
                  el("exportCatalogWorkbook").addEventListener("click", () => {
                    requestWorkbookSave("TAG_Applier_객체코드표.xlsx", effectiveCatalogCategories());
                  });
                  el("catalogImportMode").addEventListener("change", syncImportModeHint);
                  syncImportModeHint();
                  el("importCatalogWorkbook").addEventListener("click", () => {
                    el("catalogWorkbookInput").value = "";
                    el("catalogWorkbookInput").click();
                  });
                  el("convertOriginalWorkbook").addEventListener("click", () => {
                    el("originalWorkbookInput").value = "";
                    el("originalWorkbookInput").click();
                  });
                  el("catalogWorkbookInput").addEventListener("change", (event) => previewTemplateWorkbook(event.target.files[0]));
                  el("originalWorkbookInput").addEventListener("change", (event) => previewOriginalWorkbook(event.target.files[0]));
                  el("cancelImportPreview").addEventListener("click", closeImportPreview);
                  el("importPreviewModal").addEventListener("click", (event) => {
                    if (event.target === el("importPreviewModal")) closeImportPreview();
                  });
                  el("applyCatalogImport").addEventListener("click", () => {
                    const sketchup = bridge();
                    if (pendingImportToken && sketchup) {
                      if (el("applyCatalogImport").dataset.mode === "replace" && !window.confirm("Excel에 없는 기존 분류를 모두 제거하고 전체 교체할까요?")) return;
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
