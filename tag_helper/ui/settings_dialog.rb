# encoding: UTF-8

module TagApplier
  module UI
    class SettingsDialog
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
            height: 570,
            style: ::UI::HtmlDialog::STYLE_DIALOG
          )
          dlg.set_html(html)
          register_callbacks(dlg)
          dlg
        end
      end

      def register_callbacks(dlg)
        dlg.add_action_callback('ready') { schedule_payload(@app.settings_payload) }
        dlg.add_action_callback('openRuleFile') do |_context, rule_file|
          result = @app.open_rule_file(rule_file)
          execute("window.TagApplierSettings.openRuleResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('browseRuleFile') do
          result = @app.browse_rule_file
          execute("window.TagApplierSettings.browseRuleResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('saveSettings') do |_context, json|
          result = @app.save_settings(JSON.parse(json))
          execute("window.TagApplierSettings.saveResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('normalizeMovementTags') do
          result = @app.normalize_existing_movement_tags
          execute("window.TagApplierSettings.normalizeResult(#{JSON.generate(result)})")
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
                --border: #e2e8f0;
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
                --border: #334155;
                --border-focus: #818cf8;
                --text: #e5e7eb;
                --muted: #94a3b8;
                --primary: #818cf8;
                --primary-dark: #6366f1;
                --primary-light: #312e81;
                --surface: #0f172a;
                --surface-card: #1e293b;
                --success: #34d399;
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
                transition: border-color 0.15s, box-shadow 0.15s;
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
                box-shadow: 0 0 0 3px rgba(99,102,241,0.12);
              }
              .counts {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 10px;
              }
              .floor-preview {
                min-height: 34px;
                padding: 8px 12px;
                border: 1px solid var(--border);
                border-radius: var(--radius);
                background: var(--surface-card);
                color: var(--muted);
                line-height: 1.6;
                font-size: 12px;
                font-family: "Consolas", "Courier New", monospace;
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
                box-shadow: 0 2px 8px rgba(99,102,241,0.3);
                transition: background 0.15s, transform 0.1s, box-shadow 0.15s;
              }
              button:hover {
                background: var(--primary-dark);
                box-shadow: 0 4px 12px rgba(99,102,241,0.4);
                transform: translateY(-1px);
              }
              button:active { transform: translateY(0); }
              button.secondary {
                width: 100%;
                min-width: 0;
                background: var(--surface-card);
                color: var(--primary);
                border: 1px solid var(--primary);
                box-shadow: none;
              }
              button.secondary:hover {
                background: var(--primary-light);
                box-shadow: none;
              }
              .file-row {
                display: grid;
                grid-template-columns: 1fr 36px 36px;
                gap: 6px;
                align-items: center;
              }
              .icon-button {
                min-width: 36px;
                width: 36px;
                min-height: 34px;
                height: 34px;
                padding: 0;
                border: 1px solid var(--border);
                background: var(--surface-card);
                color: var(--primary);
                box-shadow: none;
                font-size: 15px;
                line-height: 1;
              }
              .icon-button:hover {
                background: var(--primary-light);
                box-shadow: none;
              }
              .message {
                margin-top: 10px;
                color: var(--success);
                font-size: 12px;
                font-weight: 500;
              }
              .message:empty { display: none; }
            </style>
          </head>
          <body>
            <div class="field">
              <label for="theme">테마</label>
              <select id="theme">
                <option value="system">시스템</option>
                <option value="light">라이트</option>
                <option value="dark">다크</option>
              </select>
            </div>
            <div class="field">
              <label for="division">기본 구분</label>
              <select id="division">
                <option value="지하철">지하철</option>
                <option value="공공시설건물">공공시설건물</option>
              </select>
            </div>
            <div class="field">
              <label for="ruleFile">Rule file</label>
              <div class="file-row">
                <input id="ruleFile" list="ruleFileOptions" autocomplete="off">
                <datalist id="ruleFileOptions"></datalist>
                <button id="browseRuleFile" class="icon-button" type="button" title="Find rule file">📁</button>
                <button id="openRuleFile" class="icon-button" type="button" title="Open rule file">✎</button>
              </div>
            </div>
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
            <div class="field">
              <label for="movementFloorOrder">이동시설 TAG 층 순서</label>
              <select id="movementFloorOrder">
                <option value="ascending">오름차순: 아래 층 먼저</option>
                <option value="descending">내림차순: 위 층 먼저</option>
                <option value="none">없음: 작성 순서 유지</option>
              </select>
            </div>
            <div class="field">
              <button id="normalizeMovementTags" class="secondary" type="button">기존 이동시설 TAG 일괄 수정</button>
            </div>
            <div class="actions">
              <button id="save" type="button">Save</button>
            </div>
            <div id="message" class="message"></div>

            <script>
              window.TagApplierSettings = (() => {
                const el = (id) => document.getElementById(id);

                function resolvedTheme(theme) {
                  if (theme === "dark" || theme === "light") return theme;
                  return window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
                }

                function applyTheme(theme) {
                  document.body.classList.toggle("theme-dark", resolvedTheme(theme) === "dark");
                }

                function defaultFloorName(prefix, index) {
                  return prefix + String(index).padStart(2, "0");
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

                function init(payload) {
                  el("theme").value = payload.theme || "system";
                  applyTheme(el("theme").value);
                  el("movementFloorOrder").value = payload.movement_floor_order || "ascending";
                  el("division").value = payload.division || "지하철";
                  setRuleOptions(payload.rule_files || [], payload.rule_file || "structure_tags.json");
                  if (payload.rule_error) el("message").textContent = payload.rule_error;
                  el("groundCount").value = payload.ground_count === undefined ? 1 : payload.ground_count;
                  el("basementCount").value = payload.basement_count === undefined ? 0 : payload.basement_count;
                  const floors = generatedFloors();
                  renderFloorInputs(floors, payload.floor || floors[0] || "F01");
                }

                function setRuleOptions(ruleFiles, selected) {
                  const input = el("ruleFile");
                  const list = el("ruleFileOptions");
                  const files = ruleFiles.length > 0 ? ruleFiles : [selected || "structure_tags.json"];
                  list.innerHTML = "";
                  files.forEach((file) => {
                    const option = document.createElement("option");
                    option.value = file;
                    list.appendChild(option);
                  });
                  input.value = selected || files[0] || "";
                }

                function readPayload() {
                  const groundCount = countValue("groundCount", 1);
                  const basementCount = countValue("basementCount", 0);
                  const floors = normalizeFloors(generatedFloors(groundCount, basementCount));
                  setDefaultFloorOptions(el("floor").value);
                  return {
                    theme: el("theme").value,
                    division: el("division").value,
                    rule_file: el("ruleFile").value,
                    floor: floors.includes(el("floor").value) ? el("floor").value : floors[0],
                    ground_count: groundCount,
                    basement_count: basementCount,
                    movement_floor_order: el("movementFloorOrder").value
                  };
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

                function openRuleResult(result) {
                  if (!result.ok) {
                    el("message").textContent = result.message || "Rule 로드 실패";
                    return;
                  }

                  el("message").textContent = result.message || "";
                }

                function browseRuleResult(result) {
                  if (!result.ok) {
                    el("message").textContent = result.message || "";
                    return;
                  }

                  setRuleOptions(result.rule_files || [], result.rule_file || "");
                  el("message").textContent = "";
                }

                document.addEventListener("DOMContentLoaded", () => {
                  el("groundCount").addEventListener("input", rebuildFloors);
                  el("groundCount").addEventListener("change", rebuildFloors);
                  el("basementCount").addEventListener("input", rebuildFloors);
                  el("basementCount").addEventListener("change", rebuildFloors);
                  el("theme").addEventListener("change", () => applyTheme(el("theme").value));
                  el("normalizeMovementTags").addEventListener("click", () => {
                    if (window.sketchup) window.sketchup.normalizeMovementTags();
                  });
                  el("browseRuleFile").addEventListener("click", () => {
                    if (window.sketchup) window.sketchup.browseRuleFile();
                  });
                  el("openRuleFile").addEventListener("click", () => {
                    if (window.sketchup) window.sketchup.openRuleFile(el("ruleFile").value);
                  });
                  el("save").addEventListener("click", () => {
                    const payload = readPayload();
                    if (payload.ground_count === 0 && payload.basement_count === 0) {
                      el("message").textContent = "지상층과 지하층 수가 모두 0일 수 없습니다.";
                      return;
                    }
                    if (window.sketchup) window.sketchup.saveSettings(JSON.stringify(payload));
                  });
                  if (window.sketchup) window.sketchup.ready();
                });

                return { init, saveResult, normalizeResult, openRuleResult, browseRuleResult };
              })();
            </script>
          </body>
          </html>
        HTML
      end
    end
  end
end
