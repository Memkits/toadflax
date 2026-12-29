
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {} $ :default
    {} (:init-fn 'app.main/main!) (:reload-fn 'app.main/reload!) (:target :browser)
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.schema/Op
  :files $ {}
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        '*abort-control $ %{} 'CodeEntry
          :code $ quote $ defref *abort-control None
          :schema $ quote $ Ref (Option shared/AbortControllerHost)
        '*gen-ai-new $ %{} 'CodeEntry
          :code $ quote $ defref *gen-ai-new (init-null-object!)
          :schema $ quote $ Ref (JsNullish JsObject)
        'ChapterToolValue $ %{} 'CodeEntry
          :code $ quote $ defunion ChapterToolValue Bool String app.schema/Chapter app.schema/NovelConfig (Map Tag String)
            List $ Map Tag String
          :schema $ quote UnionDef
        'FillEvent $ %{} 'CodeEntry
          :code $ quote $ defstruct FillEvent (:text String) (:submit? Bool)
          :schema $ quote StructDef
        'GenAiClient $ %{} 'CodeEntry
          :code $ quote $ deftrait GenAiClient (:interactions 'GenAiInteractions)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'GenAiInteractionResponseHost $ %{} 'CodeEntry
          :code $ quote $ deftrait GenAiInteractionResponseHost
            :interaction $ JsNullish JsObject
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'GenAiInteractions $ %{} 'CodeEntry
          :code $ quote $ deftrait GenAiInteractions
            .create $ Fn app.comp.container/GenAiInteractions JsObject $ -> js-ffi.shared/PromiseHost
            .get $ Fn app.comp.container/GenAiInteractions String $ -> js-ffi.shared/PromiseHost
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'append-user-message $ %{} 'CodeEntry
          :code $ quote $ defn append-user-message (messages content)
            append messages $ schema/ChatMessage :role :user :content content :thinking None
          :schema $ quote $ Fn (List schema/ChatMessage) String
            -> $ List schema/ChatMessage
        'build-function-result-input $ %{} 'CodeEntry
          :code $ quote $ defn build-function-result-input (tool-name call-id result-text)
            calcit.js/js-array $ js-object (:type |function_result) (:name tool-name) (:call_id call-id) (:result result-text)
          :schema $ quote $ Fn String String String (-> JsObject) (:features :js-ffi)
        'build-v2-request $ %{} 'CodeEntry
          :code $ quote $ defn build-v2-request (model content messages0 prev-interaction-id tools-list chapters current-chapter-id)
            match prev-interaction-id
              (:some prev-id)
                js-object (:model model) (:previous_interaction_id prev-id)
                  :input $ if
                    not $ blank? content
                    calcit.js/js-array $ js-object (:type |text) (:text content)
                    , js/undefined
                  :tools $ if (js-present? tools-list) tools-list js/undefined
              (:none)
                js-object (:model model)
                  :input $ if (empty? messages0)
                    calcit.js/js-array $ js-object (:role |user)
                      :content $ calcit.js/js-array $ js-object (:type |text) (:text content)
                    -> messages0
                      filter $ fn (m)
                        not $ blank? $ decode-map-as (:content m) 'String
                      map $ fn (m)
                        let
                            msg-content $ decode-map-as (:content m) 'String
                          js-object
                            :role $ if
                              = :assistant $ :role m
                              , |model |user
                            :content $ calcit.js/js-array $ js-object (:type |text) (:text msg-content)
                      , calcit.js/to-js-data
                  :tools $ if (js-present? tools-list) tools-list js/undefined
          :schema $ quote $ Fn String String (List schema/ChatMessage) (Option String) (JsNullish JsObject) (Map String schema/Chapter) (Option String) (-> JsObject) (:features :js-ffi)
        'call-genai-msg-v2! $ %{} 'CodeEntry
          :code $ quote $ defn call-genai-msg-v2!
            variant cursor chapters novel-config state prompt-text search? think? tools d! *text *thinking-text current-chapter-id
            println "|call v2"
            if (js-nullish? @*gen-ai-new)
              reset! *gen-ai-new $ calcit.js/new GoogleGenAI $ js-object
                :apiKey $ get-gemini-key!
                :httpOptions $ js-object $ :baseUrl |https://ja3.chenyong.life
            match (deref *abort-control)
              (:some abort)
                do (js/console.warn |Aborting-prev) (shared/abort! abort)
              (:none) &unit
            let
                gen-ai $ js-cast (deref *gen-ai-new) (quote app.comp.container/GenAiClient)
                model $ pick-model variant
                content prompt-text
                messages0 $ :messages state
                messages1 $ upsert-assistant-message messages0 | None
                _ $ println "|[→ LLM] Sending" (.len messages1) |messages
                tools-list tools
                prev-interaction-id $ :interaction-id state
              d! $ app.schema/Op :states-merge cursor state $ {} (:answer None) (:thinking None) (:loading? true) (:done? false) (:messages messages1)
              let
                  request-obj $ build-v2-request model content messages0 prev-interaction-id tools-list chapters current-chapter-id
                  interaction $ calcit.js/js-await $
                    genai-interactions gen-ai
                    , .create request-obj
                  result $ extract-interaction-outputs $ js-ffi.contract/expect-object |interaction interaction
                  answer-text $ :text result
                  function-calls $ :function-calls result
                  _ $ println "|[← LLM] Response - text:" (js-present? answer-text) |function-calls: $ .len function-calls
                  new-interaction-id $ :interaction-id result
                js/console.log "|interaction result:" result
                println "|interaction result:" new-interaction-id |calls: $ .len function-calls
                if
                  not $ empty? function-calls
                  calcit.js/js-await $ run-agent-loop-v2! gen-ai model new-interaction-id chapters novel-config d! cursor state messages1 *text *thinking-text 10 tools-list
                  d! $ app.schema/Op :states-merge cursor state $ {} (:answer answer-text) (:thinking None) (:loading? false) (:done? true)
                    :messages $ upsert-assistant-message messages1 answer-text None
                    :interaction-id new-interaction-id
            , &unit
          :schema $ quote $ Fn Tag (List respo.schema/CoordKey) (Map String schema/Chapter) schema/NovelConfig schema/ChatState String Bool Bool (JsNullish JsObject)
            Fn schema/Op (-> Unit) (:features :io :state)
            Ref String
            Ref String
            Option String
            -> Unit
            :features :io :js-ffi :state
            :async
        'chapter-tools-declarations $ %{} 'CodeEntry
          :code $ quote $ calcit.js/js-array
            js-object (:name |pause) (:description "|Pause and wait for user input")
              :parameters $ js-object (:type |object)
                :properties $ js-object $ :message
                  js-object (:type |string) (:description "|Message for the user")
                :required $ calcit.js/js-array |message
              :type |function
            js-object (:name |list-chapters) (:description "|List chapters in order")
              :parameters $ js-object (:type |object)
                :properties $ js-object $ :includeSummaries
                  js-object (:type |boolean) (:description "|Include summaries") (:default true)
                :required $ calcit.js/js-array
              :type |function
            js-object (:name |get-chapter) (:description "|Get chapter by id")
              :parameters $ js-object (:type |object)
                :properties $ js-object $ :chapterId
                  js-object (:type |string) (:description "|Chapter id")
                :required $ calcit.js/js-array |chapterId
              :type |function
            js-object (:name |create-chapter)
              :description "|Create chapter meta (title and summary) only. Content must be confirmed and filled later."
              :parameters $ js-object (:type |object)
                :properties $ js-object
                  :title $ js-object $ :type |string
                  :summary $ js-object $ :type |string
                  :position $ js-object (:type |string)
                    :enum $ calcit.js/js-array |last
                    :default |last
                :required $ calcit.js/js-array |title
              :type |function
            js-object (:name |create-chapter-after)
              :description "|Create chapter meta after specified chapter. Content must be confirmed and filled later."
              :parameters $ js-object (:type |object)
                :properties $ js-object
                  :afterChapterId $ js-object $ :type |string
                  :title $ js-object $ :type |string
                  :summary $ js-object $ :type |string
                :required $ calcit.js/js-array |afterChapterId |title
              :type |function
            js-object (:name |update-chapter-content)
              :description "|Fill or update chapter body content once title and summary are confirmed."
              :parameters $ js-object (:type |object)
                :properties $ js-object
                  :chapterId $ js-object $ :type |string
                  :content $ js-object $ :type |string
                :required $ calcit.js/js-array |chapterId |content
              :type |function
            js-object (:name |update-chapter-meta) (:description "|Update chapter title and summary only")
              :parameters $ js-object (:type |object)
                :properties $ js-object
                  :chapterId $ js-object $ :type |string
                  :title $ js-object $ :type |string
                  :summary $ js-object $ :type |string
                :required $ calcit.js/js-array |chapterId
              :type |function
            js-object (:name |get-chapter-with-neighbors) (:description "|Get chapter and neighbor summaries")
              :parameters $ js-object (:type |object)
                :properties $ js-object $ :chapterId
                  js-object $ :type |string
                :required $ calcit.js/js-array |chapterId
              :type |function
            js-object (:name |get-novel-config)
              :description "|Get overall novel settings like title and main summary"
              :parameters $ js-object (:type |object)
                :properties $ js-object
                :required $ calcit.js/js-array
              :type |function
          :schema $ quote $ Fn (-> JsObject) (:features :js-ffi)
        'comp-abort $ %{} 'CodeEntry
          :code $ quote $ defn comp-abort (t)
            span
              {}
                :class-name $ str-spaced css/font-fancy css/row-middle style-more
                :style $ {} $ :cursor :pointer
                :on-click $ fn (e d!)
                  match (deref *abort-control)
                    (:some abort)
                      do (js/console.warn |Aborting-prev) (shared/abort! abort)
                    (:none) &unit
              <> t
              space-x 8
              <> "|✕" style-abort-close
          :schema $ quote $ Fn String (-> respo.schema/Element) (:features :js-ffi :state)
        'comp-chapter-item $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-chapter-item (chapter selected? on-select on-delete)
            div
              {}
                :class-name $ if selected? (str-spaced style-chapter-item style-chapter-item-active) style-chapter-item
                :on-click $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/Op (-> Unit) (:features :io :state)
                    -> Unit
                  on-select (:order-key chapter) d!
                  , &unit
              div
                {} $ :class-name style-chapter-title
                <> $ :title chapter
              if
                blank? $ :summary chapter
                , None $ Some $ div
                  {} $ :class-name style-chapter-summary
                  <> $ :summary chapter
              span
                {} (:class-name style-chapter-delete)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op (-> Unit) (:features :io :state)
                      -> Unit
                    browser/event-stop-propagation! $ browser/event-host $ :event e
                    on-delete (:order-key chapter) d!
                    , &unit
                <> "|✕"
          :schema $ quote $ Fn schema/Chapter Bool
            Fn String
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            Fn String
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            -> respo.schema/Component
            :features :js-ffi
        'comp-chapter-preview $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-chapter-preview (chapter on-generate)
            div
              {} $ :class-name style-preview
              div
                {} $ :class-name style-section-title
                <> "|Order Key"
              div
                {} $ :class-name style-preview-summary
                <> $ :order-key chapter
              div
                {} $ :class-name style-section-title
                <> |SUMMARY
              div
                {} $ :class-name style-preview-summary
                <> $ if
                  blank? $ :summary chapter
                  , "|(空)" $ :summary chapter
              div
                {} $ :class-name style-section-title
                <> |CONTENT
              div
                {} $ :class-name style-preview-content
                <> $ if
                  blank? $ :content chapter
                  , "|(空)" $ :content chapter
              if
                blank? $ :content chapter
                Some $ div
                  {} $ :class-name $ str-spaced css/row-middle css/gap8
                  button
                    {}
                      :class-name $ str-spaced css/button
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                        on-generate d!
                        , &unit
                    <> "|生成正文"
                , None
          :schema $ quote $ Fn schema/Chapter
            Fn
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            -> respo.schema/Component
        'comp-chapter-sidebar $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-chapter-sidebar (chapters current-id on-select on-create on-delete on-generate-next)
            let
                sorted $ get-sorted-chapters chapters
              div
                {} $ :class-name style-sidebar
                div
                  {} $ :class-name $ str-spaced css/row-parted css/row-middle style-sidebar-header
                  div ({}) (<> |Chapters)
                  button
                    {} (:class-name style-chapter-create)
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                        on-create d!
                        , &unit
                    <> |New
                if (empty? sorted)
                  div
                    {} $ :class-name style-empty-state
                    <> "|No chapters"
                  list->
                    {} $ :class-name style-chapter-list
                    -> sorted $ map $ fn (ch)
                      let
                          order-key $ :order-key ch
                          current-key current-id
                        [] order-key $ comp-chapter-item ch
                          .fold current-key
                            fn () false
                            fn (selected) (= order-key selected)
                          , on-select on-delete
                button
                  {} (:class-name css/button)
                    :style $ {} $ :margin-top |16px
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                      on-generate-next d!
                      , &unit
                  <> "|Gen Next"
                div $ {} $ :style
                  {} $ :height |200px
          :schema $ quote $ Fn (Map String schema/Chapter) (Option String)
            Fn String
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            Fn
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            Fn String
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            Fn
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            -> respo.schema/Component
        'comp-container $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-container (reel on-control)
            let
                store $ :store reel
                sessions $ :sessions store
                current-session-id $ :current-session-id store
                chapters $ :chapters store
                current-chapter-id $ :current-chapter-id store
                current-chapter $ get-current-chapter chapters current-chapter-id
                states $ :states store
                plugin-states $ bind-states-value-op states $ fn (c next-state)
                  match
                    try-decode-map-as next-state $ Map respo.schema/CoordKey respo-alerts.schema/StateValue
                    (:ok m) (plugin-state-op c m)
                    (:err _)
                      plugin-state-op c $ {}
                cursor $ decode-map-as
                  .unwrap-or (get states :cursor) ([])
                  List respo.schema/CoordKey
                state $ match (get states :data)
                  (:some v)
                    match v
                      (schema/ChatState s) s
                      _ schema/chat-state
                  (:none) schema/chat-state
                done? $ :done? state
                messages $ :messages state
                model $ :model state
                is-viewing-history? $ match current-session-id
                  (:none) false
                  (:some sid)
                    .fold
                      find sessions $ fn (s)
                        = (:id s) sid
                      fn () false
                      fn (session) (:is-history? session)
                model-plugin $ use-modal-menu (>> plugin-states :model)
                  {} (; :title "|Select model")
                    :style $ {} $ :width 300
                    :backdrop-style $ {}
                    ; :card-class style-card
                    ; :backdrop-class style-backdrop
                    ; :confirm-class style-confirm
                    :items $ map models-menu $ fn (entry)
                      let[] (value label) entry $ {} (:value value) (:display label)
                    :on-result $ fn (result d!)
                      fn-type $ Fn (List respo-alerts.schema/StateValue)
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      let
                          chosen $ match (nth result 1)
                            (:some v)
                              match v
                                (Tag t) t
                                _ :gemini
                            (:none) :gemini
                        d! $ app.schema/Op :states cursor $ assoc state :model chosen
                      , &unit
                reply-plugin $ use-prompt (>> plugin-states :reply-prompt)
                  {} (:text |Follow-up) (:placeholder "|Enter your follow-up") (:multiline? true) (:button-text |Send)
                    :validator $ fn (text)
                      fn-type $ Fn String $ -> (Option String)
                      if (blank? text) (Some "|Please enter text") None
                generate-content-plugin $ use-prompt (>> plugin-states :generate-content)
                  {} (:title "|Generate Content") (:placeholder "|Describe what you want to generate") (:multiline? true) (:button-text |Generate)
                    :validator $ fn (text)
                      fn-type $ Fn String $ -> (Option String)
                      if (blank? text) (Some "|Please enter description") None
                message-box-state $ match
                  get (schema/sub-state states :message-box) :data
                  (:some v)
                    match v
                      (schema/MessageBoxState s) s
                      _ schema/message-box-state
                  (:none) schema/message-box-state
                sessions-plugin $ use-drawer (>> plugin-states :sessions-modal)
                  {} (:title "|History Sessions")
                    :style $ {} (:min-width "||max(320px,30vw)\"") (:max-width |80vw)
                    :render $ fn (on-close)
                      fn-type $ Fn
                        Fn
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                        -> respo.schema/Component
                      comp-sessions-modal sessions
                        fn (session-id d!)
                          d! $ app.schema/Op :states cursor $ -> state
                            assoc :messages $ .fold
                              find sessions $ fn (s)
                                = (:id s) (assert-type session-id String)
                              fn () $ []
                              fn (session) (:messages session)
                            assoc :done? true
                          d! $ app.schema/Op :session :session-id session-id
                        , on-close
                create-next-chapter-plugin $ use-prompt (>> plugin-states :create-next-chapter)
                  {} (:title "|Plan Next Chapter") (:placeholder "|Describe what you want for the next chapter") (:multiline? true) (:button-text |Plan)
                    :validator $ fn (text)
                      fn-type $ Fn String $ -> (Option String)
                      if (blank? text) (Some "|Please enter description") None
                novel-config $ :novel-config store
                router $ :router store
              div
                {} $ :class-name $ str-spaced css/preset css/global css/column css/fullscreen style-app-global
                comp-top-bar
                if (= router :settings)
                  assert-type
                    comp-novel-settings (schema/sub-state states :novel-settings) novel-config
                    , respo.schema/ChildNode
                  assert-type
                    if (= router :home)
                      div
                        {} $ :class-name style-main-layout
                        comp-chapter-sidebar chapters current-chapter-id
                          fn (chapter-id d!)
                            d! $ app.schema/Op :select-chapter chapter-id
                          fn (d!)
                            d! $ app.schema/Op :create-chapter
                          fn (chapter-id d!)
                            d! $ app.schema/Op :delete-chapter chapter-id
                          fn (d!)
                            let
                                sorted $ get-sorted-chapters chapters
                                last-ch $ last sorted
                              .show create-next-chapter-plugin d! $ fn (text)
                                fn-type $ Fn String (-> Unit) (:features :io :state)
                                let
                                    prompt-with-context $ .fold last-ch
                                      fn () $ str &newline &newline text
                                      fn (chapter)
                                        str |[previous-chapter-summary] (:summary chapter) &newline text
                                  submit-message! cursor chapters novel-config state prompt-with-context false false model d! current-chapter-id js/undefined
                                , &unit
                            , &unit
                        match current-chapter
                          (:some ch)
                            assert-type
                              comp-chapter-preview ch $ fn (d!)
                                .show generate-content-plugin d! $ fn (text)
                                  fn-type $ Fn String (-> Unit) (:features :io :state)
                                  submit-message! cursor chapters novel-config state text false false model d! current-chapter-id js/undefined
                                  , &unit
                                , &unit
                              , respo.schema/ChildNode
                          (:none)
                            assert-type
                              div
                                {} $ :class-name style-empty-state
                                <> "|Select a chapter to preview"
                              , respo.schema/ChildNode
                        div
                          {} $ :class-name $ str-spaced css/column style-chat-panel
                          div
                            {} $ :class-name $ str-spaced css/column css/expand style-message-area
                            div
                              {}
                                :class-name $ str-spaced css/row-parted
                                :style $ {} $ :padding |8px
                              div $ {}
                              div
                                {} (:class-name css/row-middle) (:title |History)
                                  :style $ {} $ :cursor :pointer
                                  :on-click $ fn (e d!)
                                    fn-type $ Fn respo.schema/RespoEvent
                                      Fn schema/Op (-> Unit) (:features :io :state)
                                      -> Unit
                                    .show sessions-plugin d!
                                    , &unit
                                div
                                  {} $ :class-name style-history-button
                                  comp-i |clock 16 |currentColor
                                space-x 4
                                if
                                  > (.len sessions) 0
                                  Some $ <>
                                    str $ .len sessions
                                    str-spaced css/font-fancy style-history-count
                                  , None
                            div
                              {} $ :class-name $ str-spaced css/column style-message-list
                              list->
                                {} $ :class-name $ str-spaced css/column css/gap8
                                -> messages $ map-indexed $ fn (idx msg)
                                  [] idx $ let
                                      role $ :role msg
                                      content $ :content msg
                                      thinking $ .unwrap-or (:thinking msg) |
                                    div
                                      {} $ :class-name $ str-spaced style-message-item
                                        if (= role :assistant) style-message-assistant style-message-user
                                      div
                                        {} $ :class-name style-message-role
                                        <> $ if (= role :assistant) |Assistant |You
                                      if
                                        not $ blank? thinking
                                        Some $ div
                                          {} $ :class-name style-thinking
                                          comp-md-block thinking $ {} $ :class-name style-md-content
                                        , None
                                      if (= role :assistant)
                                        if (json-pattern? content)
                                          assert-type
                                            pre $ {} (:class-name style-code-content) (:inner-text content)
                                            , respo.schema/ChildNode
                                          assert-type
                                            comp-md-block content $ {} $ :class-name style-md-content
                                            , respo.schema/ChildNode
                                        assert-type
                                          pre $ {} (:class-name style-message-text) (:inner-text content)
                                          , respo.schema/ChildNode
                                      if
                                        and (= role :assistant)
                                          or done? $ not= idx $ dec (.len messages)
                                        Some $ div
                                          {} $ :class-name $ str-spaced css/row-middle css/gap8 style-message-actions
                                          comp-copy content
                                        , None
                              div
                                {} $ :class-name css/row-parted
                                div
                                  {} $ :class-name $ str-spaced css/row-middle css/gap8
                                  if (:loading? state)
                                    Some $ div
                                      {} $ :style $ {} (:display :flex) (:justify-content :center) (:align-items :center) (:margin |8px)
                                      comp-abort |Loading...
                                    , None
                                if done?
                                  Some $ div $ {}
                                    :class-name $ str-spaced css/row-middle css/gap8
                                  , None
                              if
                                and
                                  > (.len messages) 0
                                  not is-viewing-history?
                                Some $ div
                                  {}
                                    :class-name $ str-spaced css/row
                                    :style $ {} (:padding "|8px 0") (:margin-top |48px) (:justify-content :flex-end)
                                  a
                                    {}
                                      :class-name $ str-spaced css/link style-clear-button
                                      :on-click $ fn (e d!)
                                        fn-type $ Fn respo.schema/RespoEvent
                                          Fn schema/Op (-> Unit) (:features :io :state)
                                          -> Unit
                                        d! $ app.schema/Op :states-merge cursor state $ {}
                                          :messages $ []
                                    <> |Clear
                                , None
                          comp-message-box (schema/sub-state states :message-box)
                            a $ {}
                              :inner-text $ to-string model
                              :class-name $ str-spaced style-a-toggler
                              :style $ {}
                              :on-click $ fn (e d!)
                                fn-type $ Fn respo.schema/RespoEvent
                                  Fn schema/Op (-> Unit) (:features :io :state)
                                  -> Unit
                                ; d! $ :: :change-model
                                .show model-plugin d!
                                , &unit
                            fn (text search? think? d!)
                              submit-message! cursor chapters novel-config
                                -> state (assoc :answer None) (assoc :thinking None) (assoc :done? false)
                                , text search? think? model d! current-chapter-id js/undefined
                              , &unit
                      div ({})
                        <> $ str "|Unknown router: " router
                    , respo.schema/ChildNode
                .ui model-plugin
                .ui reply-plugin
                .ui generate-content-plugin
                .ui sessions-plugin
                if dev?
                  Some $ comp-typed-reel (>> states :reel) reel ({}) on-control
                  , None
                if dev?
                  Some $ comp-inspect |Store store $ {} (:bottom 10)
                  , None
                .ui create-next-chapter-plugin
          :schema $ quote $ Fn (reel.typed/State schema/Op schema/Store)
            Fn reel.typed/Control (-> Unit) (:features :io :js-ffi :state)
            -> respo.schema/Component
            :features :io :js-ffi :state
        'comp-message-box $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-message-box (states picker-el on-submit)
            let
                cursor $ match (get states :cursor)
                  (:some v)
                    match v
                      (List xs) xs
                      _ $ assert-type ([]) (List respo.schema/CoordKey)
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                state $ match (get states :data)
                  (:some v)
                    match v
                      (schema/MessageBoxState s) s
                      _ schema/message-box-state
                  (:none) schema/message-box-state
                content $ :content state
                search? $ :search? state
                think? $ :think? state
              [] (effect-focus) (on-fill cursor state on-submit)
                div
                  {} $ :class-name $ str-spaced css/center style-message-box-panel
                  div
                    {} $ :class-name $ str-spaced css/column style-message-box
                    textarea $ {} (:value content) (:placeholder "|Prompt to try LLM...") (:id |message)
                      :class-name $ str-spaced css/textarea css/font-code! style-textbox
                      :on-input $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                        d! $ app.schema/Op :states cursor $ assoc state :content (event-text e)
                        , &unit
                      :on-keydown $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                        if
                          and
                            = 13 $ .unwrap-or
                              try-decode-map-as (:keycode e) Number
                              , 0
                            or
                              .unwrap-or
                                try-decode-map-as (:meta? e) Bool
                                , false
                              .unwrap-or
                                try-decode-map-as (:ctrl? e) Bool
                                , false
                          on-submit content search? think? d!
                        , &unit
                    space-y 4
                    div
                      {} $ :class-name css/row-parted
                      if
                        not $ blank? content
                        span
                          {} (:class-name style-clear)
                            :on-click $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn schema/Op (-> Unit) (:features :io :state)
                                -> Unit
                              d! $ app.schema/Op :states cursor $ assoc state :content |
                              .fold (browser/query-selector |#message)
                                fn () &unit
                                fn (target) (browser/element-focus! target)
                              , &unit
                          <> "|×"
                        span $ {} $ :class-name style-clear
                      div
                        {} $ :class-name $ str-spaced css/row style-gap12
                        , picker-el
                          div
                            {}
                              :class-name $ str-spaced css/row style-checkbox
                              :on-click $ fn (e d!)
                                fn-type $ Fn respo.schema/RespoEvent
                                  Fn schema/Op (-> Unit) (:features :io :state)
                                  -> Unit
                                d! $ app.schema/Op :states cursor $ assoc state :think? (not think?)
                                , &unit
                            input $ {} (:checked think?) (:type |checkbox)
                            <> |Think css/font-fancy
                          div
                            {}
                              :class-name $ str-spaced css/row style-checkbox
                              :on-click $ fn (e d!)
                                fn-type $ Fn respo.schema/RespoEvent
                                  Fn schema/Op (-> Unit) (:features :io :state)
                                  -> Unit
                                d! $ app.schema/Op :states cursor $ assoc state :search? (not search?)
                                , &unit
                            input $ {} (:checked search?) (:type |checkbox)
                            <> |Search css/font-fancy
                          button $ {}
                            :class-name $ str-spaced css/button style-submit
                            :inner-text |Submit
                            :on-click $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn schema/Op (-> Unit) (:features :io :state)
                                -> Unit
                              ; println $ :content state
                              on-submit content search? think? d!
                              , &unit
          :schema $ quote $ Fn (Map respo.schema/CoordKey schema/StoreState) respo.schema/Element
            Fn String Bool Bool
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            -> respo.schema/Component
            :features :io :js-ffi :state
        'comp-novel-settings $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-novel-settings (states novel-config)
            let
                cursor $ match (get states :cursor)
                  (:some v)
                    match v
                      (List xs) xs
                      _ $ assert-type ([]) (List respo.schema/CoordKey)
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                state $ match (get states :data)
                  (:some v)
                    match v
                      (schema/NovelConfig s) s
                      _ novel-config
                  (:none) novel-config
              div
                {} $ :class-name $ str-spaced css/column style-settings-page
                div
                  {} $ :class-name style-settings-title
                  <> "|Novel Settings"
                div
                  {} $ :class-name css/column
                  div
                    {} $ :class-name style-settings-label
                    <> |Title
                  input $ {}
                    :value $ :title state
                    :class-name css/input
                    :on-input $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                      d! $ app.schema/Op :states cursor $ assoc state :title (event-text e)
                      , &unit
                div
                  {} $ :class-name css/column
                  div
                    {} $ :class-name style-settings-label
                    <> "|Content (Novel Settings)"
                  textarea $ {}
                    :value $ :content state
                    :class-name $ str-spaced css/textarea style-settings-textarea
                    :placeholder "|Enter your novel's overall settings, world building, character profiles, etc."
                    :on-input $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                      d! $ app.schema/Op :states cursor $ assoc state :content (event-text e)
                      , &unit
                div
                  {} (:class-name css/row-middle)
                    :style $ {} (:gap 12) (:margin-top 16)
                  button
                    {} (:class-name css/button)
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                        println "|[Settings Save] Saving state:" state
                        d! $ app.schema/Op :update-novel-config $ {}
                          :title $ :title state
                          :content $ :content state
                        d! $ app.schema/Op :router :home
                        , &unit
                    <> |Save
                  button
                    {} (:class-name css/button)
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                        d! $ app.schema/Op :router :home
                        , &unit
                    <> |Cancel
          :schema $ quote $ Fn (Map respo.schema/CoordKey schema/StoreState) schema/NovelConfig (-> respo.schema/Component) (:features :io :state)
        'comp-sessions-modal $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-sessions-modal (sessions on-select on-close)
            div
              {} $ :class-name $ str-spaced css/column css/gap8 style-sessions-list
              if (empty? sessions)
                div
                  {} $ :style $ {} (:padding |12px)
                    :color $ hsl 0 0 60
                  <> "|No history sessions"
                list->
                  {} $ :class-name css/column
                  -> sessions reverse $ map $ fn (session)
                    let
                        session-id $ :id session
                        created-at $ :created-at session
                        preview $ :preview session
                        date-str $ shared/date-local-string $ shared/date-from-ms created-at
                      [] session-id $ div
                        {} $ :class-name style-session-item
                        div
                          {}
                            :style $ {} (:flex |1) (:cursor :pointer) (:min-width 0) (:overflow :hidden)
                            :on-click $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn schema/Op (-> Unit) (:features :io :state)
                                -> Unit
                              on-select session-id d!
                              on-close d!
                              , &unit
                          div
                            {} $ :style $ {} (:font-size |12px)
                              :color $ hsl 0 0 60
                            <> date-str
                          div
                            {} $ :style $ {} (:margin-top |4px) (:white-space :nowrap) (:overflow :hidden) (:text-overflow :ellipsis) (:max-height |1.2em) (:line-height |1.2)
                            <> preview
                        div
                          {} (:class-name style-delete-button)
                            :on-click $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn schema/Op (-> Unit) (:features :io :state)
                                -> Unit
                              browser/event-stop-propagation! $ browser/event-host $ :event e
                              d! $ app.schema/Op :remove-session session-id
                              , &unit
                          <> "|✕"
          :schema $ quote $ Fn (List schema/ChatSession)
            Fn String
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            Fn
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
            -> respo.schema/Component
            :features :io :js-ffi :state
        'comp-top-bar $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-top-bar ()
            div
              {} $ :class-name $ str-spaced css/row-parted style-top-bar
              div
                {}
                  :class-name $ str-spaced css/row-middle style-logo
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/Op :router :home
                comp-i :trello 20 |black
                space-x 8
                div ({}) (<> |Toadflax)
              div
                {} $ :class-name css/row-middle
                a
                  {} (:class-name css/link)
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      d! $ app.schema/Op :router :settings
                  <> "|Novel Settings"
          :schema $ quote $ Fn (-> respo.schema/Component)
        'create-session $ %{} 'CodeEntry
          :code $ quote $ defn create-session (messages model)
            let
                first-msg $ .fold (first messages)
                  fn () "|New chat"
                  fn (message) (:content message)
                end $ if
                  < (.len first-msg) 100
                  .len first-msg
                  , 100
              schema/ChatSession :id (generate-session-id) :created-at
                :timestamp $ shared/date-now-snapshot
                , :messages messages :model model :preview (&str:slice first-msg 0 end) :is-history? false
          :schema $ quote $ Fn (List schema/ChatMessage) Tag (-> schema/ChatSession)
        'effect-focus $ %{} 'CodeEntry
          :code $ quote $ defeffect effect-focus () (action el at?)
            when (= action :mount)
              browser/set-timeout!
                fn () $ .fold
                  browser/element-query-selector (browser/element-host el) |textarea
                  fn () &unit
                  fn (target)
                    browser/element-select! $ browser/selectable-element-host target
                , 0
          :schema $ quote $ Fn (-> respo.schema/Effect) (:features :js-ffi)
        'empty-chapter-tool-result $ %{} 'CodeEntry
          :code $ quote $ def empty-chapter-tool-result ({})
          :schema $ quote $ Map Tag (JsNullish ChapterToolValue)
        'encode-tool-neighbor $ %{} 'CodeEntry
          :code $ quote $ defn encode-tool-neighbor (neighbor)
            match neighbor
              (:none) None
              (:some chapter)
                Some $ {}
                  :id $ :order-key chapter
                  :title $ :title chapter
                  :summary $ :summary chapter
          :schema $ quote $ Fn (Option schema/Chapter)
            -> $ Option $ Map Tag String
        'event-text $ %{} 'CodeEntry
          :code $ quote $ defn event-text (event)
            decode-map-as (:value event) 'String
          :schema $ quote $ Fn respo.schema/RespoEvent (-> String)
        'extract-interaction-object $ %{} 'CodeEntry
          :code $ quote $ defn extract-interaction-object (resp)
            let
                typed-resp $ js-cast resp 'app.comp.container/GenAiInteractionResponseHost
                inner $ .-interaction typed-resp
              if (js-present? inner) (js-ffi.contract/expect-object |interaction inner) (js-ffi.contract/expect-object |interaction-response resp)
          :schema $ quote $ Fn JsObject (-> JsObject) (:features :js-ffi)
        'extract-interaction-outputs $ %{} 'CodeEntry
          :code $ quote $ defn extract-interaction-outputs (interaction)
            let
                stringify-fn $ js-cast js/JSON.stringify $ Fn JsObject (-> String) (:features :js-ffi)
                parsed $ match
                  json:parse $ stringify-fn interaction
                  (:ok jv) jv
                  (:err msg) (raise msg)
              match parsed
                (:object data)
                  let
                      interaction-id $ json-field-str data |id |
                      outputs $ match (get data |outputs)
                        (:some v)
                          match v
                            (:array xs) xs
                            _ $ assert-type ([]) (List JsonValue)
                        (:none)
                          assert-type ([]) (List JsonValue)
                      text-output $ find outputs $ fn (output)
                        match output
                          (:object o)
                            = (json-field-str o |type |) |text
                          _ false
                      function-calls $ foldl outputs
                        assert-type ([]) (List schema/ToolCall)
                        fn (acc output)
                          match output
                            (:object o)
                              if
                                = (json-field-str o |type |) |function_call
                                let
                                    args $ match (get o |arguments)
                                      (:some av)
                                        match av
                                          (:object _) av
                                          _ $ raise "|Expected map for :arguments"
                                      (:none)
                                        JsonValue :object $ {}
                                  conj acc $ schema/ToolCall :name (json-field-str o |name |) :arguments args :id $ json-field-str o |id |
                                , acc
                            _ acc
                      text-str $ match text-output
                        (:some o)
                          match o
                            (:object m) (json-field-str m |text |)
                            _ |
                        (:none) |
                    schema/InteractionResult :text text-str :function-calls function-calls :interaction-id interaction-id
                _ $ raise "|Expected JSON object for interaction"
          :schema $ quote $ Fn JsObject (-> schema/InteractionResult) (:features :js-ffi)
        'genai-interactions $ %{} 'CodeEntry
          :code $ quote $ defn genai-interactions (client) (.-interactions client)
          :schema $ quote $ Fn GenAiClient (-> GenAiInteractions) (:features :js-ffi)
        'generate-session-id $ %{} 'CodeEntry
          :code $ quote $ defn generate-session-id ()
            str $ :timestamp $ shared/date-now-snapshot
          :schema $ quote $ Fn (-> String)
        'get-current-chapter $ %{} 'CodeEntry
          :code $ quote $ defn get-current-chapter (chapters selected)
            .fold selected
              fn () None
              fn (key) (get chapters key)
          :schema $ quote $ Fn (Map String schema/Chapter) (Option String)
            -> $ Option schema/Chapter
        'get-gemini-key! $ %{} 'CodeEntry
          :code $ quote $ defn get-gemini-key! ()
            let
                key $ browser/storage-get-or |gemini-key |
              if (blank? key)
                let
                    v $ .unwrap-or (browser/prompt! "|Required gemini-key in localStorage") |
                  if (blank? v) (raise "|key is empty")
                    do (browser/storage-set! |gemini-key v) v
                , key
          :schema $ quote $ Fn (-> String) (:features :js-ffi)
        'get-sorted-chapters $ %{} 'CodeEntry
          :code $ quote $ defn get-sorted-chapters (chapters)
            let
                init $ []
              foldl
                sort
                  &set:to-list $ keys chapters
                  , &compare
                , init $ fn (acc key)
                  match (get chapters key)
                    (:some ch) (conj acc ch)
                    (:none) acc
          :schema $ quote $ Fn (Map String schema/Chapter)
            -> $ List schema/Chapter
        'handle-chapter-tool-call $ %{} 'CodeEntry
          :code $ quote $ defn handle-chapter-tool-call (tool-name raw-args chapters d! novel-config) (println "|Tool call:" tool-name)
            let
                args0 $ match raw-args
                  (:object m) m
                  _ $ assert-type ({}) (Map String JsonValue)
                chapters0 chapters
                sorted-keys $ sort
                  &set:to-list $ keys chapters0
                  , &compare
                neighbor-summaries $ fn (chapter-key)
                  fn-type $ Fn String $ ->
                    Map Tag $ JsNullish ChapterToolValue
                  let
                      idx $ .unwrap-or
                        index-of sorted-keys $ decode-map-as chapter-key 'String
                        , -1
                      previous $ if (> idx 0)
                        .fold
                          get sorted-keys $ dec idx
                          fn () None
                          fn (key) (get chapters0 key)
                        , None
                      next $ if
                        and (>= idx 0)
                          < idx $ dec $ .len sorted-keys
                        .fold
                          get sorted-keys $ inc idx
                          fn () None
                          fn (key) (get chapters0 key)
                        , None
                    let
                        with-prev $ match (encode-tool-neighbor previous)
                          (:some m) (.assoc empty-chapter-tool-result :previous m)
                          (:none) empty-chapter-tool-result
                      match (encode-tool-neighbor next)
                        (:some m) (.assoc with-prev :next m)
                        (:none) with-prev
                title $ json-field-str args0 |title |Untitled
                summary $ json-field-str args0 |summary |
                content0 $ json-field-str args0 |content |
                chapter-id $ let
                    v $ json-field-str args0 |chapterId |
                  if (blank? v) (json-field-str args0 |chapter_id |) v
                after-id $ let
                    v $ json-field-str args0 |afterChapterId |
                  if (blank? v) (json-field-str args0 |after_chapter_id |) v
              println "|[Tool Args] novel-config:" novel-config
              cond
                  = tool-name |pause
                  .assoc (.assoc empty-chapter-tool-result :ok? true) :message $ json-field-str args0 |message "|Pause requested"
                (= tool-name |list-chapters)
                  .assoc (.assoc empty-chapter-tool-result :ok? true) :chapters $ let
                      init $ []
                    foldl sorted-keys init $ fn (acc k)
                      match (get chapters0 k)
                        (:none) acc
                        (:some ch)
                          conj acc $ {} (:id k) (:order-key k)
                            :title $ :title ch
                            :summary $ :summary ch
                (= tool-name |get-chapter)
                  .fold (get chapters0 chapter-id)
                    fn () $ .assoc (.assoc empty-chapter-tool-result :ok? false) :error |Chapter-not-found
                    fn (ch)
                      .assoc (.assoc empty-chapter-tool-result :ok? true) :chapter ch
                (= tool-name |create-chapter)
                  let
                      new-key $ match (last sorted-keys)
                        (:none) mid-id
                        (:some last-key) (bisect last-key max-id)
                      new-chapter $ {} (:order-key new-key) (:title title) (:summary summary) (:content |)
                    d! $ app.schema/Op :create-chapter-with title summary |
                    .assoc (.assoc empty-chapter-tool-result :ok? true) :chapter new-chapter
                (= tool-name |create-chapter-after)
                  let
                      idx $ .unwrap-or (index-of sorted-keys after-id) -1
                      next-key $ if
                        and (>= idx 0)
                          < idx $ dec $ .len sorted-keys
                        .unwrap-or
                          get sorted-keys $ inc idx
                          , max-id
                        , max-id
                      new-key $ if (>= idx 0) (bisect after-id next-key)
                        match (last sorted-keys)
                          (:none) mid-id
                          (:some last-key) (bisect last-key max-id)
                      new-chapter $ {} (:order-key new-key) (:title title) (:summary summary) (:content |)
                    d! $ app.schema/Op :create-chapter-after after-id title summary |
                    .assoc (.assoc empty-chapter-tool-result :ok? true) :chapter new-chapter
                (= tool-name |update-chapter-content)
                  do
                    d! $ app.schema/Op :update-chapter chapter-id $ {} (:content content0)
                    .assoc empty-chapter-tool-result :ok? true
                (= tool-name |update-chapter-meta)
                  let
                      updates0 $ assert-type ({}) (Map Tag String)
                      updates1 $ match (get args0 |title)
                        (:some v)
                          match v
                            (:string s) (.assoc updates0 :title s)
                            (:null) updates0
                            _ $ raise "|Expected string for field: title"
                        (:none) updates0
                      updates $ match (get args0 |summary)
                        (:some v)
                          match v
                            (:string s) (.assoc updates1 :summary s)
                            (:null) updates1
                            _ $ raise "|Expected string for field: summary"
                        (:none) updates1
                    d! $ app.schema/Op :update-chapter chapter-id updates
                    .assoc empty-chapter-tool-result :ok? true
                (= tool-name |get-chapter-with-neighbors)
                  .fold (get chapters0 chapter-id)
                    fn () $ .assoc (.assoc empty-chapter-tool-result :ok? false) :error |Chapter-not-found
                    fn (ch)
                      .merge
                        .assoc (.assoc empty-chapter-tool-result :ok? true) :chapter ch
                        neighbor-summaries chapter-id
                (= tool-name |get-novel-config)
                  .assoc (.assoc empty-chapter-tool-result :ok? true) :config novel-config
                true $ .assoc (.assoc empty-chapter-tool-result :ok? false) :error "|Unknown tool"
          :schema $ quote $ Fn String JsonValue (Map String schema/Chapter)
            Fn schema/Op (-> Unit) (:features :io :state)
            , schema/NovelConfig
              -> $ Map Tag $ JsNullish ChapterToolValue
              :features :io :js-ffi :state
        'init-null-object! $ %{} 'CodeEntry
          :code $ quote $ defn init-null-object! () js/null
          :schema $ quote $ Fn
            -> $ JsNullish JsObject
            :features :js-ffi
        'json-field-str $ %{} 'CodeEntry
          :code $ quote $ defn json-field-str (entries key default-val)
            match (get entries key)
              (:some v)
                match v
                  (:string s) s
                  (:null) default-val
                  _ $ raise $ str "|Expected string for field: " key
              (:none) default-val
          :schema $ quote $ Fn (Map String JsonValue) String String (-> String)
        'json-pattern? $ %{} 'CodeEntry
          :code $ quote $ defn json-pattern? (text)
            or (starts-with? text |{) (starts-with? text |[)
          :schema $ quote $ Fn String (-> Bool) (:features :js-ffi)
        'make-fill-event $ %{} 'CodeEntry
          :code $ quote $ defn make-fill-event (text submit?)
            any:box $ FillEvent :text text :submit? submit?
          :schema $ quote $ Fn String Bool (-> Any)
        'models-menu $ %{} 'CodeEntry
          :code $ quote $ def models-menu
            [] ([] :gemini-flash "|Gemini Flash 3") ([] :gemini-pro "|Gemini Pro 3") ([] :gemini-flash-lite "|Gemini Flash Lite 2.5")
          :schema $ quote $ List (Tuple Tag String)
        'on-fill $ %{} 'CodeEntry
          :code $ quote $ defn on-fill (cursor state on-submit)
            respo.schema/RespoListener :name :on-fill :handler $ fn (event dispatch!)
              fn-type $ Fn Any
                Fn schema/Op (-> Unit) (:features :io :state)
                -> Unit
                :features :io :state
              match (any:downcast event FillEvent)
                (:some info)
                  let
                      text $ :text info
                      submit? $ :submit? info
                      search? $ :search? state
                      think? $ :think? state
                    dispatch! $ app.schema/Op :states cursor $ assoc state :content text
                    when submit? $ on-submit text search? think? dispatch!
                    , &unit
                (:none) &unit
          :schema $ quote $ Fn (List respo.schema/CoordKey) schema/MessageBoxState
            Fn String Bool Bool
              Fn schema/Op (-> Unit) (:features :io :state)
              -> Unit
              :features :io :state
            -> respo.schema/RespoListener
        'pick-model $ %{} 'CodeEntry
          :code $ quote $ defn pick-model (variant)
            match variant (:gemini-pro |gemini-3-pro-preview) (:gemini-flash-lite |gemini-2.5-flash-lite) (_ |gemini-3-flash-preview)
          :schema $ quote $ Fn Tag (-> String)
        'plugin-state-op $ %{} 'CodeEntry
          :code $ quote $ defn plugin-state-op (cursor state)
            let
                init $ assert-type ({}) (Map respo.schema/CoordKey schema/StoreState)
                converted $ foldl (to-pairs state) init $ fn (acc pair)
                  let
                      k $ nth pair 0
                      v $ nth pair 1
                    match v
                      (Bool b) (.assoc acc k b)
                      (Number n) (.assoc acc k n)
                      (String s) (.assoc acc k s)
                      (Tag t) (.assoc acc k t)
                      _ acc
              app.schema/Op :legacy-states cursor converted
          :schema $ quote $ Fn (List respo.schema/CoordKey) (Map respo.schema/CoordKey respo-alerts.schema/StateValue) (-> schema/Op)
        'run-agent-loop-v2! $ %{} 'CodeEntry
          :code $ quote $ defn run-agent-loop-v2!
            gen-ai model interaction-id chapters novel-config d! cursor state messages1 *text *thinking-text max-rounds tools
            println "|looping round:" max-rounds |id: interaction-id
            if (<= max-rounds 0)
              do (js/console.warn "|Max rounds reached")
                d! $ app.schema/Op :states-merge cursor state $ {} (:loading? false) (:done? true)
              let
                  prev-interaction-response $ calcit.js/js-await $
                    js-cast (.-interactions gen-ai) 'app.comp.container/GenAiInteractions
                    , .get interaction-id
                  prev-interaction $ extract-interaction-object $ js-ffi.contract/expect-object |interaction-response prev-interaction-response
                  result $ extract-interaction-outputs prev-interaction
                  function-calls $ :function-calls result
                  new-interaction-id $ :interaction-id result
                match (first function-calls)
                  (:none)
                    do (println "|No more calls, stopping loop.")
                      d! $ app.schema/Op :states-merge cursor state $ {} (:loading? false) (:done? true)
                        :answer $ :text result
                        :messages $ upsert-assistant-message messages1 (:text result) None
                        :interaction-id new-interaction-id
                  (:some first-call)
                    let
                        tool-name $ :name first-call
                        tool-args $ :arguments first-call
                        call-id $ :id first-call
                        tool-result $ handle-chapter-tool-call tool-name tool-args chapters d! novel-config
                      if (= tool-name |pause)
                        d! $ app.schema/Op :states-merge cursor state $ {} (:loading? false) (:done? true)
                        let
                            result-text $ decode-map-as
                              js/JSON.stringify $ calcit.js/to-js-data tool-result
                              , 'String
                            followup-input $ build-function-result-input tool-name call-id result-text
                            followup-req $ js-object (:model model) (:previous_interaction_id new-interaction-id) (:input followup-input)
                              :tools $ if (js-nullish? tools) js/undefined tools
                            followup-interaction $ calcit.js/js-await $
                              genai-interactions gen-ai
                              , .create followup-req
                            followup-result $ extract-interaction-outputs $ js-ffi.contract/expect-object |next-interaction followup-interaction
                            final-text $ :text followup-result
                            final-interaction-id $ :interaction-id followup-result
                          d! $ app.schema/Op :states-merge cursor state $ {} (:answer final-text)
                            :messages $ upsert-assistant-message messages1 final-text None
                            :interaction-id final-interaction-id
                          calcit.js/js-await $ run-agent-loop-v2! gen-ai model final-interaction-id chapters novel-config d! cursor state messages1 *text *thinking-text (dec max-rounds) tools
            , &unit
          :schema $ quote $ Fn GenAiClient String String (Map String schema/Chapter) schema/NovelConfig
            Fn schema/Op (-> Unit) (:features :io :state)
            List respo.schema/CoordKey
            , schema/ChatState (List schema/ChatMessage) (Ref String) (Ref String) Number (JsNullish JsObject) (-> Unit) (:features :io :js-ffi :state) (:async)
        'save-current-session $ %{} 'CodeEntry
          :code $ quote $ defn save-current-session (store state)
            if
              empty? $ :messages state
              , store $ let
                  session $ assoc
                    create-session (:messages state) (:model state)
                    , :is-history? true
                assoc store :sessions $ append (:sessions store) session
          :schema $ quote $ Fn schema/Store schema/ChatState (-> schema/Store)
        'style-a-toggler $ %{} 'CodeEntry
          :code $ quote $ defstyle style-a-toggler
            {}
              |& $ {} (:cursor :pointer) (:background-color :white) (:color :black)
              "|.focus-within &" $ {} $ :color :black
          :schema $ quote String
        'style-abort-close $ %{} 'CodeEntry
          :code $ quote $ defstyle style-abort-close
            {} $ |& $ {} (:vertical-align :middle) (:font-size 10)
          :schema $ quote String
        'style-app-global $ %{} 'CodeEntry
          :code $ quote $ defstyle style-app-global
            {}
                str "|& ." style-code-block
                {} $ :max-width |90vw
              |& $ {} (:color |#999) (:transition-duration |300ms)
                :background-color $ hsl 0 0 98
                :touch-action :none
              |&:hover $ {} (:color |#777)
                :background-color $ hsl 0 0 100
          :schema $ quote String
        'style-chapter-create $ %{} 'CodeEntry
          :code $ quote $ defstyle style-chapter-create
            {}
              |& $ {} (:padding "|4px 8px") (:border-radius |8px)
                :border $ str "|1px solid " $ hsl 0 0 85
                :background-color $ hsl 0 0 100
                :cursor :pointer
                :font-size |12px
              |&:hover $ {} $ :background-color (hsl 0 0 96)
          :schema $ quote String
        'style-chapter-delete $ %{} 'CodeEntry
          :code $ quote $ defstyle style-chapter-delete
            {}
              |& $ {} (:position :absolute) (:right |8px) (:top |8px) (:font-size |12px)
                :color $ hsl 0 80 60
                :opacity 0.4
                :cursor :pointer
              |&:hover $ {} $ :opacity 1
          :schema $ quote String
        'style-chapter-item $ %{} 'CodeEntry
          :code $ quote $ defstyle style-chapter-item
            {}
              |& $ {} (:padding "|8px 10px") (:border-radius |8px)
                :border $ str "|1px solid " $ hsl 0 0 90
                :background-color $ hsl 0 0 100
                :cursor :pointer
                :position :relative
              |&:hover $ {} $ :background-color (hsl 0 0 96)
          :schema $ quote String
        'style-chapter-item-active $ %{} 'CodeEntry
          :code $ quote $ defstyle style-chapter-item-active
            {} $ |& $ {}
              :background-color $ hsl 200 80 96
              :border $ str "|1px solid " $ hsl 200 80 80
          :schema $ quote String
        'style-chapter-list $ %{} 'CodeEntry
          :code $ quote $ defstyle style-chapter-list
            {} $ |& $ {} (:display :flex) (:flex-direction :column) (:gap |8px)
          :schema $ quote String
        'style-chapter-summary $ %{} 'CodeEntry
          :code $ quote $ defstyle style-chapter-summary
            {} $ |& $ {} (:margin-top |4px) (:font-size |12px)
              :color $ hsl 0 0 50
          :schema $ quote String
        'style-chapter-title $ %{} 'CodeEntry
          :code $ quote $ defstyle style-chapter-title
            {} $ |& $ {} (:font-size |14px) (:font-weight |600)
              :color $ hsl 0 0 20
          :schema $ quote String
        'style-chat-panel $ %{} 'CodeEntry
          :code $ quote $ defstyle style-chat-panel
            {} $ |& $ {} (:width |600px)
              :border-left $ str "|1px solid " $ hsl 0 0 92
              :background-color $ hsl 0 0 99
              :display :flex
              :flex-direction :column
              :min-width 0
          :schema $ quote String
        'style-checkbox $ %{} 'CodeEntry
          :code $ quote $ defstyle style-checkbox
            {} $ |& $ {} (:cursor :pointer) (:user-select :none) (:font-size 12) (:line-height |28px) (:vertical-align :middle)
          :schema $ quote String
        'style-clear $ %{} 'CodeEntry
          :code $ quote $ defstyle style-clear
            {} $ |& $ {} (:opacity 0.4) (:padding "|4px 8px") (:display :inline-block) (:height |24px)
          :schema $ quote String
        'style-clear-button $ %{} 'CodeEntry
          :code $ quote $ defstyle style-clear-button
            {}
              |& $ {} (:font-size 14) (:padding "|4px 12px") (:opacity 0.6) (:cursor :pointer)
                :color $ hsl 0 80 60
              |&:hover $ {} $ :opacity 1
          :schema $ quote String
        'style-code-content $ %{} 'CodeEntry
          :code $ quote $ defstyle style-code-content
            {} $ |& $ {} (:line-height |1.5) (:font-size 13)
          :schema $ quote String
        'style-delete-button $ %{} 'CodeEntry
          :code $ quote $ defstyle style-delete-button
            {}
              |& $ {} (:padding "|4px 8px") (:font-size |18px) (:font-weight |50)
                :color $ hsl 0 80 50
                :opacity 0.5
                :cursor :pointer
                :transition "|opacity 0.15s, color 0.15s"
                :user-select :none
              |&:hover $ {} (:opacity 1)
                :color $ hsl 0 90 45
              |&:active $ {} (:opacity 1)
                :color $ hsl 0 90 40
          :schema $ quote String
        'style-empty-state $ %{} 'CodeEntry
          :code $ quote $ defstyle style-empty-state
            {} $ |& $ {} (:padding |12px)
              :color $ hsl 0 0 60
              :font-size |13px
          :schema $ quote String
        'style-empty-text $ %{} 'CodeEntry
          :code $ quote $ defstyle style-empty-text
            {} $ |& $ {}
              :color $ hsl 0 0 65
              :font-style |italic
          :schema $ quote String
        'style-fill $ %{} 'CodeEntry
          :code $ quote $ defstyle style-fill
            {}
              |& $ {} (:cursor :pointer) (:user-select :none) (:display :inline-flex) (:align-items :center) (:justify-content :center) (:transition-duration |200ms)
                :color $ hsl 0 0 80
                :margin "|0 4px 0 8px"
              |&:hover $ {}
                :color $ hsl 0 0 40
                :transform "|scale(1.06)"
          :schema $ quote String
        'style-font-code $ %{} 'CodeEntry
          :code $ quote $ def style-font-code "|Source Code Pro, monospace"
          :schema $ quote String
        'style-font-fancy $ %{} 'CodeEntry
          :code $ quote $ def style-font-fancy "|Georgia, serif"
          :schema $ quote String
        'style-gap12 $ %{} 'CodeEntry
          :code $ quote $ defstyle style-gap12
            {} $ |& $ {} (:gap 12)
          :schema $ quote String
        'style-history-button $ %{} 'CodeEntry
          :code $ quote $ defstyle style-history-button
            {} $ |& $ {} (:font-size |20px)
              :color $ hsl 200 80 60
              :height |14px
              :line-height |14px
              :display :flex
              :align-items :center
              :justify-content :center
              |&:hover $ {} $ :color (hsl 200 80 50)
          :schema $ quote String
        'style-history-count $ %{} 'CodeEntry
          :code $ quote $ defstyle style-history-count
            {} $ |& $ {}
              :color $ hsl 200 80 60
              :font-size |12px
              :display :inline-block
          :schema $ quote String
        'style-logo $ %{} 'CodeEntry
          :code $ quote $ defstyle style-logo
            {} $ |& $ {} (:font-size 24) (:cursor :pointer) (:font-family style-font-fancy) (:font-weight |600)
              :color $ hsl 200 80 40
          :schema $ quote String
        'style-main-layout $ %{} 'CodeEntry
          :code $ quote $ defstyle style-main-layout
            {} $ |& $ {} (:display :flex) (:flex |1) (:min-height 0)
          :schema $ quote String
        'style-md-content $ %{} 'CodeEntry
          :code $ quote $ defstyle style-md-content
            {} $ "|& .md-p" $ {} (:margin "|16px 0") (:line-height |1.6)
          :schema $ quote String
        'style-message-actions $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-actions
            {} $ |& $ {} (:margin-top 6) (:justify-content :flex-end) (:width |100%)
          :schema $ quote String
        'style-message-area $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-area
            {} $ |& $ {} (:flex 2) (:overflow :scroll)
          :schema $ quote String
        'style-message-assistant $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-assistant
            {} $ |& $ {} (:align-self :flex-start)
          :schema $ quote String
        'style-message-box $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-box
            {}
              |& $ {} (:width |100%) (:max-width |100%) (:padding |8px) (:margin 0) (:transition-duration |300ms) (:transition-property |height)
              |&:focus-within $ {} $ :opacity 1
          :schema $ quote String
        'style-message-box-panel $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-box-panel
            {}
              |& $ {} (:position :relative) (:width |100%) (:padding "|8px 12px")
                :background-color $ hsl 0 0 100 0.9
                :border-top $ str "|1px solid " $ hsl 0 0 90
              |&.focus-within $ {} $ :background-color (hsl 0 0 100)
          :schema $ quote String
        'style-message-item $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-item
            {} $ |& $ {} (:line-height |1.6)
          :schema $ quote String
        'style-message-list $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-list
            {} $ |& $ {} (:flex 2) (:padding "|40px 24px 20vh 24px") (:width |100%) (:max-width |1400px) (:margin :auto) (:position :relative)
          :schema $ quote String
        'style-message-role $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-role
            {} $ |& $ {} (:font-size 12)
              :color $ hsl 0 0 50
              :margin-bottom 6
              :padding-right |16px
          :schema $ quote String
        'style-message-text $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-text
            {} $ |& $ {} (:white-space :pre-wrap) (:line-height |1.6) (:margin 0) (:padding-right |16px)
          :schema $ quote String
        'style-message-user $ %{} 'CodeEntry
          :code $ quote $ defstyle style-message-user
            {}
              |& $ {} (:align-self :flex-end)
                :background-color $ hsl 0 0 96
                :padding "|12px 0 12px 16px"
                :border-radius 10
                :max-height |240px
                :max-width |100%
                :overflow-y :auto
              |&::-webkit-scrollbar $ {} $ :width |4px
              |&::-webkit-scrollbar-thumb $ {}
                :background-color $ hsl 0 0 80
                :border-radius |2px
              |&::-webkit-scrollbar-track $ {} $ :background-color :transparent
          :schema $ quote String
        'style-more $ %{} 'CodeEntry
          :code $ quote $ defstyle style-more
            {}
              |& $ {} (:text-align :center) (:min-width 80)
                :background-color $ hsl 0 0 94
                :border-radius 16
                :padding "|4px 12px"
                :margin "|8px 0"
                :white-space :nowrap
                :display :inline-block
              |&:hover $ {} $ :box-shadow
                str "|1px 1px 4px " $ hsl 0 0 0 0.2
          :schema $ quote String
        'style-preview $ %{} 'CodeEntry
          :code $ quote $ defstyle style-preview
            {} $ |& $ {} (:flex |1) (:min-width 0) (:padding "|16px 20px") (:overflow :auto)
          :schema $ quote String
        'style-preview-content $ %{} 'CodeEntry
          :code $ quote $ defstyle style-preview-content
            {} $ |& $ {} (:padding "|8px 0")
              :color $ hsl 0 0 20
          :schema $ quote String
        'style-preview-summary $ %{} 'CodeEntry
          :code $ quote $ defstyle style-preview-summary
            {} $ |& $ {} (:font-size |13px)
              :color $ hsl 0 0 45
              :margin-bottom |12px
              :line-height |1.5
          :schema $ quote String
        'style-preview-title $ %{} 'CodeEntry
          :code $ quote $ defstyle style-preview-title
            {} $ |& $ {} (:font-size |20px) (:font-weight |600)
              :color $ hsl 0 0 20
              :margin-bottom |8px
          :schema $ quote String
        'style-reply-actions $ %{} 'CodeEntry
          :code $ quote $ defstyle style-reply-actions
            {} $ |& $ {} (:margin "|8px 12px") (:justify-content :flex-start) (:width |100%)
          :schema $ quote String
        'style-reply-button $ %{} 'CodeEntry
          :code $ quote $ defstyle style-reply-button
            {}
              |& $ {} (:text-align :center) (:min-width 80)
                :background-color $ hsl 0 0 100
                :border-radius 16
                :padding "|4px 12px"
                :margin "|8px 0"
                :white-space :nowrap
                :display :inline-block
              |&:hover $ {} $ :box-shadow
                str "|1px 1px 4px " $ hsl 0 0 0 0.2
          :schema $ quote String
        'style-section-title $ %{} 'CodeEntry
          :code $ quote $ defstyle style-section-title
            {} $ |& $ {} (:font-size |12px) (:font-weight |600)
              :color $ hsl 0 0 50
              :margin-bottom |4px
              :text-transform |uppercase
              :letter-spacing |0.5px
          :schema $ quote String
        'style-session-item $ %{} 'CodeEntry
          :code $ quote $ defstyle style-session-item
            {} $ |& $ {} (:padding |12px)
              :border-bottom $ str "|1px solid " $ hsl 0 0 90
              :display :flex
              :flex-direction :row
              :align-items :center
              :gap |12px
              |:hover $ {} $ :background-color (hsl 0 0 96)
          :schema $ quote String
        'style-sessions-list $ %{} 'CodeEntry
          :code $ quote $ defstyle style-sessions-list
            {} $ |& $ {} (:flex |1) (:overflow-y :auto) (:min-width |300px)
          :schema $ quote String
        'style-settings-label $ %{} 'CodeEntry
          :code $ quote $ defstyle style-settings-label
            {} $ |& $ {} (:font-size 13)
              :color $ hsl 0 0 60
              :margin-bottom 4
          :schema $ quote String
        'style-settings-page $ %{} 'CodeEntry
          :code $ quote $ defstyle style-settings-page
            {} $ |& $ {} (:padding 24) (:gap 16) (:max-width 800) (:min-width |80%) (:margin :auto)
          :schema $ quote String
        'style-settings-textarea $ %{} 'CodeEntry
          :code $ quote $ defstyle style-settings-textarea
            {} $ |& $ {} (:height 400) (:font-family style-font-code)
          :schema $ quote String
        'style-settings-title $ %{} 'CodeEntry
          :code $ quote $ defstyle style-settings-title
            {} $ |& $ {} (:font-size 20) (:font-weight |600) (:margin-bottom 16)
          :schema $ quote String
        'style-sidebar $ %{} 'CodeEntry
          :code $ quote $ defstyle style-sidebar
            {} $ |& $ {} (:width |320px)
              :border-right $ str "|1px solid " $ hsl 0 0 92
              :background-color $ hsl 0 0 98
              :overflow-y :auto
              :padding "|12px 12px"
          :schema $ quote String
        'style-sidebar-header $ %{} 'CodeEntry
          :code $ quote $ defstyle style-sidebar-header
            {} $ |& $ {} (:padding "|4px 4px 8px 4px") (:font-size 12)
              :color $ hsl 0 0 50
          :schema $ quote String
        'style-submit $ %{} 'CodeEntry
          :code $ quote $ defstyle style-submit
            {} $ |& $ {}
          :schema $ quote String
        'style-textbox $ %{} 'CodeEntry
          :code $ quote $ defstyle style-textbox
            {}
              |& $ {} (:border-radius 12) (:height "|max(100px,15vh)") (:width |100%) (:transition-duration |320ms) (:border :none) (:background-color :transparent)
              |&.focus-within $ {} (:height "|max(240px,32vh)") (:border :none) (:box-shadow :none)
          :schema $ quote String
        'style-thinking $ %{} 'CodeEntry
          :code $ quote $ defstyle style-thinking
            {}
              |& $ {} (:max-height 200) (:overflow :auto) (:padding "|12px 16px")
                :background-color $ hsl 0 0 96
                :font-size 12
                :line-height |1.8
                :color $ hsl 0 0 50
                :border-radius 8
                :margin-bottom 12
                :border $ str "|1px solid " $ hsl 0 0 90
              "|& .md-p" $ {} $ :margin "|4px 0"
          :schema $ quote String
        'style-top-bar $ %{} 'CodeEntry
          :code $ quote $ defstyle style-top-bar
            {} $ |& $ {} (:height |48px) (:padding "|0 16px")
              :border-bottom $ str "|1px solid " $ hsl 0 0 90
              :background-color $ hsl 0 0 98
          :schema $ quote String
        'submit-message! $ %{} 'CodeEntry
          :code $ quote $ defn submit-message!
            cursor chapters novel-config state prompt-text search? think? model d! current-chapter-id tools
            let
                chapters0 chapters
                state0 state
                current-id current-chapter-id
                sorted-keys $ sort
                  &set:to-list $ keys chapters0
                  , &compare
                idx $ .fold current-id
                  fn () -1
                  fn (key)
                    .unwrap-or (index-of sorted-keys key) -1
                context $ if (>= idx 0)
                  match current-id
                    (:none) |
                    (:some cid)
                      match (get chapters0 cid)
                        (:none) |
                        (:some curr-ch)
                          let
                              prev-text $ if (> idx 0)
                                .fold
                                  get sorted-keys $ dec idx
                                  fn () |
                                  fn (prev-key)
                                    .fold (get chapters0 prev-key)
                                      fn () |
                                      fn (prev-ch)
                                        str |prev: (:title prev-ch) "| "
                                , |
                              next-text $ if
                                < idx $ dec $ .len sorted-keys
                                .fold
                                  get sorted-keys $ inc idx
                                  fn () |
                                  fn (next-key)
                                    .fold (get chapters0 next-key)
                                      fn () |
                                      fn (next-ch)
                                        str |next: (:title next-ch) "| "
                                , |
                            str "|[current chapter] Generating content for: " (:title curr-ch) &newline "|[context] " prev-text next-text
                  , |
                full-prompt $ if (empty? context) prompt-text $ str context &newline &newline prompt-text
                messages0 $ :messages state0
                state1 $ assoc state0 :messages $ append-user-message messages0 full-prompt
                *text $ ref |
                *thinking-text $ ref |
                model0 model
              d! $ app.schema/Op :states cursor state1
              match
                try-js $ calcit.js/js-await $ call-genai-msg-v2! model0 cursor chapters0 novel-config state1 full-prompt search? think? tools d! *text *thinking-text current-id
                (:ok _) &unit
                (:err e)
                  let
                      err-text $ str "|Failed to load: " e
                    d! $ app.schema/Op :states cursor $ -> state0
                      assoc :answer $ Some err-text
                      assoc :loading? false
                      assoc :done? true
                      assoc :messages $ upsert-assistant-message messages0 err-text None
                    , &unit
            , &unit
          :schema $ quote $ Fn (List respo.schema/CoordKey) (Map String schema/Chapter) schema/NovelConfig schema/ChatState String Bool Bool Tag
            Fn schema/Op (-> Unit) (:features :io :state)
            Option String
            JsNullish JsObject
            -> Unit
            :features :io :js-ffi :state
            :async
        'upsert-assistant-message $ %{} 'CodeEntry
          :code $ quote $ defn upsert-assistant-message (messages content thinking)
            let
                message $ schema/ChatMessage :role :assistant :content content :thinking thinking
              match (last messages)
                (:some previous)
                  if
                    = :assistant $ :role previous
                    assoc messages
                      dec $ .len messages
                      , message
                    append messages message
                (:none) (append messages message)
          :schema $ quote $ Fn (List schema/ChatMessage) String (Option String)
            -> $ List schema/ChatMessage
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.container $ :require (respo-ui.css :as css)
          respo.css :refer $ defstyle
          respo.util.format :refer $ hsl
          respo.core :refer $ defcomp defeffect <> >> list-> div button textarea span input a pre img
          respo.comp.space :refer $ space-x space-y
          respo.comp.inspect :refer $ comp-inspect
          reel.comp.reel :refer $ comp-typed-reel
          app.config :refer $ dev?
          respo-md.comp.md :refer $ comp-md-block style-code-block
          respo-ui.comp :refer $ comp-copy comp-close
          |@google/genai :refer $ GoogleGenAI Modality
          feather.core :refer $ comp-i
          bisection-key.core :refer $ bisect min-id mid-id max-id
          js-ffi.shared :as shared
          js-ffi.browser :as browser
          respo-alerts.util :refer $ read-field
          app.schema :as schema
          respo.hooks :refer $ bind-states-value-op
          respo-alerts.core :refer $ use-modal-menu use-prompt use-drawer
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'dev? $ %{} 'CodeEntry
          :code $ quote $ def dev?
            = |dev $ .unwrap-or (get-env |mode) |release
          :schema $ quote Bool
        'site $ %{} 'CodeEntry
          :code $ quote $ def site
            {} $ :storage-key |toadflax
          :schema $ quote $ Map Tag String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.config
    'app.main $ %{} 'FileEntry
      :defs $ {}
        '*mounted? $ %{} 'CodeEntry
          :code $ quote $ defref *mounted? false
          :schema $ quote $ Ref Bool
        '*reel $ %{} 'CodeEntry
          :code $ quote $ defref *reel (schema/new-reel)
          :schema $ quote $ Ref (typed/State schema/Op schema/Store)
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op)
            reset! *reel $ typed/record-op updater (deref *reel) op (generate-id!)
              :timestamp $ shared/date-now-snapshot
            when @*mounted? $ render-app!
            , &unit
          :schema $ quote $ Fn schema/Op (-> Unit) (:features :io :state)
        'dispatch-control! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch-control! (control)
            reset! *reel $ typed/apply-control updater (deref *reel) control
            when @*mounted? $ render-app!
            , &unit
          :schema $ quote $ Fn typed/Control (-> Unit) (:features :io :state)
        'install-input-policy! $ %{} 'CodeEntry
          :code $ quote $ defn install-input-policy! ()
            browser/add-event-listener! |dblclick $ fn (event) (event .prevent-default!)
            js/window.addEventListener |wheel
              fn (event)
                fn-type $ Fn JsObject (-> Unit) (:features :js-ffi)
                let
                    mouse $ js-cast event 'js-ffi.browser/MouseEventHost
                  when (.-ctrl-key? mouse) (mouse .prevent-default!)
                  , &unit
              js-object $ :passive false
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :js-ffi)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            println |Running-mode: $ if config/dev? |dev |release
            when config/dev? $ calcit.js/load-console-formatter!
            match
              browser/storage-get $ .unwrap-or (get config/site :storage-key) |toadflax
              (:some content)
                dispatch! $ app.schema/Op :hydrate-storage $ schema/parse-store content
              (:none) &unit
            reset! *mounted? true
            render-app!
            listen-devtools! |k dispatch-control!
            browser/add-event-listener! |beforeunload $ fn (event) (persist-storage!)
            browser/document-add-event-listener! |visibilitychange $ fn (event)
              match (browser/visibility-state)
                (:hidden) (persist-storage!)
                _ &unit
            install-input-policy!
            println |App-started.
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry
          :code $ quote $ defn mount-target ()
            match (dom/query-selector |.app)
              (:some element) element
              (:none) (raise |Missing-app-mount-element)
          :schema $ quote $ Fn (-> respo.dom/DomElement)
        'persist-storage! $ %{} 'CodeEntry
          :code $ quote $ defn persist-storage! ()
            println |Saved-at $ shared/date-local-string $ shared/date-from-ms
              :timestamp $ shared/date-now-snapshot
            browser/storage-set! |toadflax $ format-cirru-edn $ :store @*reel
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            if (js-nullish? build-errors)
              do (clear-cache!)
                reset! *reel $ typed/refresh updater @*reel schema/store
                render-app!
                let
                    hud-str! $ js-cast hud! $ Fn String String (-> Unit) (:features :io :js-ffi)
                  hud-str! |ok~ |Ok
              let
                  hud-val! $ js-cast hud! $ Fn String JsObject (-> Unit) (:features :io :js-ffi)
                hud-val! |error build-errors
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :code $ quote $ defn render-app! ()
            respo.core/render-with! (mount-target)
              fn () $ comp-container @*reel dispatch-control!
              , dispatch!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.main $ :require
          respo.core :refer $ render! clear-cache!
          app.comp.container :refer $ comp-container submit-message!
          app.updater :refer $ updater
          app.schema :as schema
          reel.util :refer $ listen-devtools!
          app.config :as config
          |./calcit.build-errors :default build-errors
          |bottom-tip :default hud!
          respo.controller.client :refer $ send-to-component!
          js-ffi.browser :as browser
          js-ffi.shared :as shared
          reel.typed :as typed
          respo.ffi.browser :as dom
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'Chapter $ %{} 'CodeEntry
          :code $ quote $ defstruct Chapter (:order-key String)
            :id $ Option String
            :title String
            :summary String
            :content String
          :schema $ quote StructDef
        'ChatMessage $ %{} 'CodeEntry
          :code $ quote $ defstruct ChatMessage (:role Tag) (:content String)
            :thinking $ Option String
          :schema $ quote StructDef
        'ChatPatchValue $ %{} 'CodeEntry
          :code $ quote $ defunion ChatPatchValue String Bool Tag (Option String) (List app.schema/ChatMessage)
          :schema $ quote UnionDef
        'ChatSession $ %{} 'CodeEntry
          :code $ quote $ defstruct ChatSession (:id String) (:created-at Number)
            :messages $ List app.schema/ChatMessage
            :model Tag
            :preview String
            :is-history? Bool
          :schema $ quote StructDef
        'ChatState $ %{} 'CodeEntry
          :code $ quote $ defstruct ChatState
            :answer $ Option String
            :thinking $ Option String
            :loading? Bool
            :done? Bool
            :messages $ List app.schema/ChatMessage
            :interaction-id $ Option String
            :model Tag
          :schema $ quote StructDef
        'InteractionResult $ %{} 'CodeEntry
          :code $ quote $ defstruct InteractionResult (:text String)
            :function-calls $ List app.schema/ToolCall
            :interaction-id String
          :schema $ quote StructDef
        'MessageBoxState $ %{} 'CodeEntry
          :code $ quote $ defstruct MessageBoxState (:content String) (:search? Bool) (:think? Bool)
          :schema $ quote StructDef
        'NovelConfig $ %{} 'CodeEntry
          :code $ quote $ defstruct NovelConfig (:title String) (:content String)
          :schema $ quote StructDef
        'Op $ %{} 'CodeEntry
          :code $ quote $ defenum Op
            :update-novel-config $ Map Tag String
            :router Tag
            :states (List respo.schema/CoordKey) UiState
            :legacy-states (List respo.schema/CoordKey) (Map respo.schema/CoordKey StoreState)
            :states-merge (List respo.schema/CoordKey) app.schema/ChatState $ Map Tag app.schema/ChatPatchValue
            :hydrate-storage app.schema/Store
            :save-session app.schema/ChatState
            :session Tag String
            :remove-session String
            :create-chapter
            :create-chapter-with String String String
            :create-chapter-after String String String String
            :select-chapter String
            :delete-chapter String
            :update-chapter String $ Map Tag String
          :schema $ quote EnumDef
        'Store $ %{} 'CodeEntry
          :code $ quote $ defstruct Store
            :states $ Map respo.schema/CoordKey app.schema/StoreState
            :sessions $ List app.schema/ChatSession
            :current-session-id $ Option String
            :model $ Option Tag
            :chapters $ Map String app.schema/Chapter
            :current-chapter-id $ Option String
            :router Tag
            :novel-config app.schema/NovelConfig
          :schema $ quote StructDef
        'StoreState $ %{} 'CodeEntry
          :code $ quote $ defunion StoreState Bool Number String Tag (List respo.schema/CoordKey) UiState (Map respo.schema/CoordKey StoreState)
          :schema $ quote UnionDef
        'ToolCall $ %{} 'CodeEntry
          :code $ quote $ defstruct ToolCall (:name String) (:arguments JsonValue) (:id String)
          :schema $ quote StructDef
        'UiState $ %{} 'CodeEntry
          :code $ quote $ defunion UiState ChatState MessageBoxState NovelConfig
          :schema $ quote UnionDef
        'apply-chat-patch $ %{} 'CodeEntry
          :code $ quote $ defn apply-chat-patch (state changes)
            let
                answer $ match (get changes :answer)
                  (:some v)
                    match v
                      (Option o) o
                      (String s) (Some s)
                      _ $ :answer state
                  (:none) (:answer state)
                thinking $ match (get changes :thinking)
                  (:some v)
                    match v
                      (Option o) o
                      (String s) (Some s)
                      _ $ :thinking state
                  (:none) (:thinking state)
                loading? $ match (get changes :loading?)
                  (:some v)
                    match v
                      (Bool b) b
                      _ $ :loading? state
                  (:none) (:loading? state)
                done? $ match (get changes :done?)
                  (:some v)
                    match v
                      (Bool b) b
                      _ $ :done? state
                  (:none) (:done? state)
                messages $ match (get changes :messages)
                  (:some v)
                    match v
                      (List ms) ms
                      _ $ :messages state
                  (:none) (:messages state)
                interaction-id $ match (get changes :interaction-id)
                  (:some v)
                    match v
                      (Option o) o
                      (String s) (Some s)
                      _ $ :interaction-id state
                  (:none) (:interaction-id state)
                model $ match (get changes :model)
                  (:some v)
                    match v
                      (Tag t) t
                      _ $ :model state
                  (:none) (:model state)
              ChatState :answer answer :thinking thinking :loading? loading? :done? done? :messages messages :interaction-id interaction-id :model model
          :schema $ quote $ Fn ChatState (Map Tag ChatPatchValue) (-> ChatState)
        'chat-state $ %{} 'CodeEntry
          :code $ quote $ def chat-state
            ChatState :answer None :thinking None :loading? false :done? false :messages ([]) :interaction-id None :model :gemini
          :schema $ quote ChatState
        'decode-chapter-edn $ %{} 'CodeEntry
          :code $ quote $ defn decode-chapter-edn (raw fallback-key)
            match raw
              (:map entries)
                let
                    order-key $ match
                      get entries $ EdnValue :tag |order-key
                      (:some v)
                        match v
                          (:string s) s
                          _ fallback-key
                      (:none) fallback-key
                    id $ match
                      get entries $ EdnValue :tag |id
                      (:some v)
                        match v
                          (:string s) (Some s)
                          _ None
                      (:none) None
                    title $ match
                      get entries $ EdnValue :tag |title
                      (:some v)
                        match v
                          (:string s) s
                          _ |
                      (:none) |
                    summary $ match
                      get entries $ EdnValue :tag |summary
                      (:some v)
                        match v
                          (:string s) s
                          _ |
                      (:none) |
                    content $ match
                      get entries $ EdnValue :tag |content
                      (:some v)
                        match v
                          (:string s) s
                          _ |
                      (:none) |
                  Chapter :order-key order-key :id id :title title :summary summary :content content
              _ $ Chapter :order-key fallback-key :id None :title | :summary | :content |
          :schema $ quote $ Fn EdnValue String (-> Chapter)
        'decode-chat-message-edn $ %{} 'CodeEntry
          :code $ quote $ defn decode-chat-message-edn (raw)
            match raw
              (:map entries)
                let
                    role $ match
                      get entries $ EdnValue :tag |role
                      (:some v)
                        match v
                          (:tag s) (to-tag s)
                          (:string s) (to-tag s)
                          _ :user
                      (:none) :user
                    content $ match
                      get entries $ EdnValue :tag |content
                      (:some v)
                        match v
                          (:string s) s
                          _ |
                      (:none) |
                    thinking $ match
                      get entries $ EdnValue :tag |thinking
                      (:some v)
                        match v
                          (:string s) (Some s)
                          _ None
                      (:none) None
                  ChatMessage :role role :content content :thinking thinking
              _ $ ChatMessage :role :user :content | :thinking None
          :schema $ quote $ Fn EdnValue (-> ChatMessage)
        'decode-chat-session-edn $ %{} 'CodeEntry
          :code $ quote $ defn decode-chat-session-edn (raw)
            match raw
              (:map entries)
                let
                    id $ match
                      get entries $ EdnValue :tag |id
                      (:some v)
                        match v
                          (:string s) s
                          _ |
                      (:none) |
                    created-at $ match
                      get entries $ EdnValue :tag |created-at
                      (:some v)
                        match v
                          (:number n) n
                          _ 0
                      (:none) 0
                    messages $ match
                      get entries $ EdnValue :tag |messages
                      (:some v)
                        match v
                          (:list xs) (map xs decode-chat-message-edn)
                          _ $ assert-type ([]) (List ChatMessage)
                      (:none)
                        assert-type ([]) (List ChatMessage)
                    model $ match
                      get entries $ EdnValue :tag |model
                      (:some v)
                        match v
                          (:tag s) (to-tag s)
                          (:string s) (to-tag s)
                          _ :gemini
                      (:none) :gemini
                    preview $ match
                      get entries $ EdnValue :tag |preview
                      (:some v)
                        match v
                          (:string s) s
                          _ |
                      (:none) |
                    is-history? $ match
                      get entries $ EdnValue :tag |is-history?
                      (:some v)
                        match v
                          (:bool b) b
                          _ false
                      (:none) false
                  ChatSession :id id :created-at created-at :messages messages :model model :preview preview :is-history? is-history?
              _ $ ChatSession :id | :created-at 0 :messages ([]) :model :gemini :preview | :is-history? false
          :schema $ quote $ Fn EdnValue (-> ChatSession)
        'decode-novel-config-edn $ %{} 'CodeEntry
          :code $ quote $ defn decode-novel-config-edn (raw)
            match raw
              (:map entries)
                let
                    title $ match
                      get entries $ EdnValue :tag |title
                      (:some v)
                        match v
                          (:string s) s
                          _ $ :title novel-config
                      (:none) (:title novel-config)
                    content $ match
                      get entries $ EdnValue :tag |content
                      (:some v)
                        match v
                          (:string s) s
                          _ $ :content novel-config
                      (:none) (:content novel-config)
                  NovelConfig :title title :content content
              _ novel-config
          :schema $ quote $ Fn EdnValue (-> NovelConfig)
        'decode-store-edn $ %{} 'CodeEntry
          :code $ quote $ defn decode-store-edn (raw)
            match raw
              (:map entries)
                let
                    sessions $ match
                      get entries $ EdnValue :tag |sessions
                      (:some v)
                        match v
                          (:list xs) (map xs decode-chat-session-edn)
                          _ $ assert-type ([]) (List ChatSession)
                      (:none)
                        assert-type ([]) (List ChatSession)
                    chapters $ match
                      get entries $ EdnValue :tag |chapters
                      (:some v)
                        match v
                          (:map ch-entries)
                            let
                                init $ assert-type ({}) (Map String Chapter)
                              foldl (to-pairs ch-entries) init $ fn (acc pair)
                                match (nth pair 0)
                                  (:string k)
                                    .assoc acc k $ decode-chapter-edn (nth pair 1) k
                                  _ acc
                          _ $ assert-type ({}) (Map String Chapter)
                      (:none)
                        assert-type ({}) (Map String Chapter)
                    current-session-id $ match
                      get entries $ EdnValue :tag |current-session-id
                      (:some v)
                        match v
                          (:string s) (Some s)
                          _ None
                      (:none) None
                    current-chapter-id $ match
                      get entries $ EdnValue :tag |current-chapter-id
                      (:some v)
                        match v
                          (:string s) (Some s)
                          _ None
                      (:none) None
                    model $ match
                      get entries $ EdnValue :tag |model
                      (:some v)
                        match v
                          (:tag s)
                            Some $ to-tag s
                          (:string s)
                            Some $ to-tag s
                          _ None
                      (:none) None
                    router $ match
                      get entries $ EdnValue :tag |router
                      (:some v)
                        match v
                          (:tag s) (to-tag s)
                          (:string s) (to-tag s)
                          _ :home
                      (:none) :home
                    config $ match
                      get entries $ EdnValue :tag |novel-config
                      (:some v) (decode-novel-config-edn v)
                      (:none) novel-config
                  Store :states ({}) :sessions sessions :current-session-id current-session-id :model model :chapters chapters :current-chapter-id current-chapter-id :router router :novel-config config
              _ store
          :schema $ quote $ Fn EdnValue (-> Store)
        'empty-records $ %{} 'CodeEntry
          :code $ quote $ def empty-records ([])
          :schema $ quote $ List (typed/Record Op)
        'message-box-state $ %{} 'CodeEntry
          :code $ quote $ def message-box-state (MessageBoxState :content | :search? false :think? false)
          :schema $ quote MessageBoxState
        'new-reel $ %{} 'CodeEntry
          :code $ quote $ defn new-reel ()
            typed/State :base store :store store :records empty-records :pointer None :stopped? false :display? false :merged? false
          :schema $ quote $ Fn
            -> $ typed/State Op Store
        'novel-config $ %{} 'CodeEntry
          :code $ quote $ def novel-config (NovelConfig :title | :content |)
          :schema $ quote NovelConfig
        'parse-store $ %{} 'CodeEntry
          :code $ quote $ defn parse-store (raw)
            match (edn:parse raw)
              (:ok edn) (decode-store-edn edn)
              (:err _) store
          :schema $ quote $ Fn String (-> Store)
        'store $ %{} 'CodeEntry
          :code $ quote $ def store
            Store :states
              assert-type
                {} $ :cursor $ assert-type ([]) (List respo.schema/CoordKey)
                Map respo.schema/CoordKey StoreState
              , :sessions ([]) :current-session-id None :model None :chapters ({}) :current-chapter-id None :router :home :novel-config novel-config
          :schema $ quote Store
        'sub-state $ %{} 'CodeEntry
          :code $ quote $ defn sub-state (states key)
            let
                cursor $ match (get states :cursor)
                  (:some v)
                    match v
                      (List xs) xs
                      _ $ assert-type ([]) (List respo.schema/CoordKey)
                  (:none)
                    assert-type ([]) (List respo.schema/CoordKey)
                branch $ match (get states key)
                  (:some v)
                    match v
                      (Map m) m
                      _ $ assert-type ({}) (Map respo.schema/CoordKey StoreState)
                  (:none)
                    assert-type ({}) (Map respo.schema/CoordKey StoreState)
              .assoc branch :cursor $ conj cursor key
          :schema $ quote $ Fn (Map respo.schema/CoordKey StoreState) respo.schema/CoordKey
            -> $ Map respo.schema/CoordKey StoreState
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.schema $ :require (reel.typed :as typed)
    'app.updater $ %{} 'FileEntry
      :defs $ {}
        'update-store-state $ %{} 'CodeEntry
          :code $ quote $ defn update-store-state (states cursor data)
            match (.first cursor)
              (:none) (.assoc states :data data)
              (:some key)
                let
                    child $ match (.get states key)
                      (:some existing)
                        match existing
                          (Map m) m
                          _ $ assert-type ({}) (Map respo.schema/CoordKey schema/StoreState)
                      (:none)
                        assert-type ({}) (Map respo.schema/CoordKey schema/StoreState)
                  .assoc states key $ update-store-state child (.rest cursor) data
          :schema $ quote $ Fn (Map respo.schema/CoordKey schema/StoreState) (List respo.schema/CoordKey) schema/StoreState
            -> $ Map respo.schema/CoordKey schema/StoreState
        'updater $ %{} 'CodeEntry
          :code $ quote $ defn updater (store op op-id op-time)
            match op
              (:update-novel-config updates)
                let
                    prev $ :novel-config store
                  assoc store :novel-config $ schema/NovelConfig :title
                    .unwrap-or (get updates :title) (:title prev)
                    , :content $ .unwrap-or (get updates :content) (:content prev)
              (:router route) (assoc store :router route)
              (:states cursor state)
                assoc store :states $ update-store-state (:states store) cursor state
              (:legacy-states cursor state)
                assoc store :states $ update-store-state (:states store) cursor state
              (:states-merge cursor state changes)
                let
                    next-state $ schema/apply-chat-patch state changes
                  assoc store :states $ update-store-state (:states store) cursor next-state
              (:hydrate-storage data) data
              (:save-session state)
                assoc (save-current-session store state) :current-session-id None
              (:session mode id)
                assoc store :current-session-id $ Some id
              (:remove-session id)
                assoc store :sessions $ filter (:sessions store)
                  fn (session)
                    not= (:id session) id
              (:create-chapter)
                let
                    chapters $ :chapters store
                    key $ match
                      last $ sort
                        &set:to-list $ keys chapters
                        , &compare
                      (:none) mid-id
                      (:some last-key) (bisect last-key max-id)
                    chapter $ schema/Chapter :order-key key :id None :title "|New Chapter" :summary | :content |
                  -> store
                    assoc :chapters $ assoc chapters key chapter
                    assoc :current-chapter-id $ Some key
              (:create-chapter-with title summary content)
                let
                    chapters $ :chapters store
                    key $ match
                      last $ sort
                        &set:to-list $ keys chapters
                        , &compare
                      (:none) mid-id
                      (:some last-key) (bisect last-key max-id)
                    chapter $ schema/Chapter :order-key key :id None :title title :summary summary :content content
                  -> store
                    assoc :chapters $ assoc chapters key chapter
                    assoc :current-chapter-id $ Some key
              (:create-chapter-after after-key title summary content)
                let
                    chapters $ :chapters store
                    sorted $ sort
                      &set:to-list $ keys chapters
                      , &compare
                    idx $ .unwrap-or (index-of sorted after-key) -1
                    next $ .unwrap-or
                      get sorted $ inc idx
                      , max-id
                    key $ if (>= idx 0) (bisect after-key next)
                      match (last sorted)
                        (:none) mid-id
                        (:some last-key) (bisect last-key max-id)
                    chapter $ schema/Chapter :order-key key :id None :title title :summary summary :content content
                  -> store
                    assoc :chapters $ assoc chapters key chapter
                    assoc :current-chapter-id $ Some key
              (:select-chapter key)
                assoc store :current-chapter-id $ Some key
              (:delete-chapter key)
                -> store
                  assoc :chapters $ dissoc (:chapters store) key
                  assoc :current-chapter-id None
              (:update-chapter key updates)
                match
                  get (:chapters store) key
                  (:some chapter)
                    let
                        next-ch $ schema/Chapter :order-key (:order-key chapter) :id (:id chapter) :title
                          .unwrap-or (get updates :title) (:title chapter)
                          , :summary
                            .unwrap-or (get updates :summary) (:summary chapter)
                            , :content $ .unwrap-or (get updates :content) (:content chapter)
                      assoc store :chapters $ assoc (:chapters store) key next-ch
                  (:none) store
          :schema $ quote $ Fn schema/Store schema/Op String Number (-> schema/Store)
          :tests $ [] $ %{} 'TestEntry (:name |typed-state-key)
            :code $ quote $ let
                next $ app.updater/updater app.schema/store
                  app.schema/Op :states ([] :message-box) (app.schema/MessageBoxState :content |hi :search? false :think? false)
                  , |test 0
                states $ :states next
              assert= true $ contains? states :message-box
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater $ :require
          respo.cursor :refer $ update-states update-states-merge
          app.comp.container :refer $ save-current-session generate-session-id
          bisection-key.core :refer $ bisect min-id mid-id max-id
          app.schema :as schema
          respo-alerts.util :refer $ read-field
