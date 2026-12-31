const $ = selector => document.querySelector(selector)
const all = selector => [...document.querySelectorAll(selector)]
const root = document.documentElement
const copy = {
  zh: {
    name: '中文', page: 'VibeKey Elements · 优篮子 AU05 的 Mac 菜单栏控制器',
    skip: '跳到正文', demo: '在线试按', panel: '菜单栏', start: '开始使用', get: '下载',
    themes: ['跟随系统', '浅色', '深色'], appearance: '外观',
    headlineFirst: '三颗键，', headlineSecond: '一枚旋钮', stop: '。',
    lead: '为优篮子 AU05 的按键和旋钮自定义快捷键。在 Mac 菜单栏试按映射、开关麦克风、调节降噪。',
    download: '下载 Mac 版', latest: '最新版本',
    model: '优篮子 AU05', finish: '月光银', sample: '优篮子 AU05 示例按键',
    dialPress: '按下旋钮', left: '左旋', right: '右旋', down: '下滚 ↓', up: '上滚 ↑',
    tap: '短按', hold: '长按 0.2 秒', returnKey: '回车 ↵', holdMap: '长按 0.2 秒 · ⌘V',
    erase: '删除 ⌘⌫', paste: '粘贴 ⌘V', hint: '点按按键、长按 K2，或拖动旋钮。',
    panelFirst: '在菜单栏里，', panelSecond: '配好每一颗键。', views: '面板视图',
    map: '按键', trial: '试按', device: '设备', settings: '设置',
    descriptions: {
      map: ['给按键和旋钮分配动作', '点右侧卡片选中要编辑的按键或旋钮。可以选预设、录制快捷键或输入 Shell 命令。普通模式下，操作 AU05 会执行绑定的动作。'],
      trial: ['先试按，再执行', '点「试按」，确认按钮变成「结束」。操作 AU05、点左侧设备图，或按 1–3、空格、←/→ 预览动作。右侧卡片仍可选中编辑。点「结束」或关掉面板后，按键恢复正常执行。'],
      device: ['调节硬件与电源', '查看连接状态、电量和固件版本，调节机身指示灯、闲置待机和深度休眠时间，也可以让设备保持连接。'],
      settings: ['切换语言、检查权限', '在「设置 → 通用 → 语言」直接切换简体中文、英语或法语，也可以跟随系统。这里还能检查输入监控和辅助功能权限、恢复默认按键、检查更新。']
    },
    fullShot: '查看原图', shotMissing: '截图暂不可用',
    setup: '第一次连接 AU05', install: '安装应用', connect: '连接设备', grant: '授权并试按',
    installText: '打开 DMG，把 VibeKey Elements 拖到「应用程序」并启动。菜单栏会出现应用图标。',
    connectText: '插入 2.4 GHz 接收器，打开 AU05。也可以用 USB 线连接。若显示「等待设备响应」，请先唤醒设备。',
    grantText: '按提示允许「输入监控」和「辅助功能」。打开菜单栏面板，选择「试按」，按一下设备上的键。',
    note: '免费开源 · 已通过 Apple 公证', guide: '使用指南', notes: '版本记录'
  },
  en: {
    name: 'EN', page: 'VibeKey Elements — Ulanzi AU05 controls for Mac',
    skip: 'Skip to content', demo: 'Try it', panel: 'Menu bar', start: 'Get started', get: 'Download',
    themes: ['System', 'Light', 'Dark'], appearance: 'Appearance',
    headlineFirst: 'Three keys.', headlineSecond: 'One dial', stop: '.',
    lead: 'Give the keys and dial on your Ulanzi AU05 their own shortcuts. Preview mappings and control the microphone and noise reduction from your Mac menu bar.',
    download: 'Download for Mac', latest: 'Latest release',
    model: 'Ulanzi AU05', finish: 'Moonlight Silver', sample: 'Ulanzi AU05 sample controls',
    dialPress: 'Press dial', left: 'Turn left', right: 'Turn right', down: 'Scroll ↓', up: 'Scroll ↑',
    tap: 'Tap', hold: 'Hold 0.2 s', returnKey: 'Return ↵', holdMap: 'Hold 0.2 s · ⌘V',
    erase: 'Delete ⌘⌫', paste: 'Paste ⌘V', hint: 'Tap a key, hold K2, or drag the dial.',
    panelFirst: 'Set it up in', panelSecond: 'the menu bar.', views: 'Panel views',
    map: 'Controls', trial: 'Test', device: 'Device', settings: 'Settings',
    descriptions: {
      map: ['Map the keys and dial', 'Select a card on the right to edit a key or dial gesture. Choose a preset, record a shortcut, or enter a shell command. In normal mode, the AU05 runs the action you assign.'],
      trial: ['Preview an action before running it', 'Choose Test and check that the button says Done. Try the AU05, the device image, or 1–3, Space and ←/→. Select cards on the right to edit. Choose Done or close the panel to resume normal use.'],
      device: ['Manage the hardware and power', 'Check the connection, battery and firmware. Set the indicator lights, idle standby and deep sleep timers, or keep the device connected.'],
      settings: ['Change the language and check permissions', 'Under Settings → General → Language, choose English, Simplified Chinese, French, or System Default. Here you can also check Input Monitoring and Accessibility permissions, reset mappings, or check for updates.']
    },
    fullShot: 'View full size', shotMissing: 'Screenshot unavailable',
    setup: 'Connect your AU05', install: 'Install the app', connect: 'Connect the AU05', grant: 'Grant access and test',
    installText: 'Open the DMG, drag VibeKey Elements to Applications and launch it. Look for the app icon in the menu bar.',
    connectText: 'Plug in the 2.4 GHz receiver and switch on your AU05, or connect it with a USB cable. Wake the device if you see “Receiver only”.',
    grantText: 'Allow Input Monitoring and Accessibility when prompted. Open the menu bar panel, choose Test, and press a key on your AU05.',
    note: 'Free and open source · Notarized by Apple', guide: 'User guide', notes: 'Release notes'
  },
  fr: {
    name: 'FR', page: 'VibeKey Elements — Pilotez votre Ulanzi AU05 sur Mac',
    skip: 'Aller au contenu', demo: 'Essayer', panel: 'Barre des menus', start: 'Premiers pas', get: 'Télécharger',
    themes: ['Système', 'Clair', 'Sombre'], appearance: 'Apparence',
    headlineFirst: 'Trois touches.', headlineSecond: 'Une molette', stop: '.',
    lead: 'Personnalisez votre Ulanzi AU05 et testez vos raccourcis. Réglez le micro et la réduction du bruit dans la barre des menus du Mac.',
    download: 'Télécharger pour Mac', latest: 'Dernière version',
    model: 'Ulanzi AU05', finish: 'Argent lunaire', sample: 'Commandes de démonstration de l’Ulanzi AU05',
    dialPress: 'Appui molette', left: 'À gauche', right: 'À droite', down: 'Défiler ↓', up: 'Défiler ↑',
    tap: 'Appui court', hold: 'Appui de 0,2 s', returnKey: 'Entrée ↵', holdMap: '0,2 s d’appui → ⌘V',
    erase: 'Supprimer ⌘⌫', paste: 'Coller ⌘V', hint: 'Appuyez sur une touche, maintenez K2 ou faites glisser la molette.',
    panelFirst: 'Tout se règle dans', panelSecond: 'la barre des menus.', views: 'Vues du panneau',
    map: 'Commandes', trial: 'Tester', device: 'Appareil', settings: 'Réglages',
    descriptions: {
      map: ['Configurez les touches et la molette', 'Sélectionnez une carte à droite pour modifier une commande. Choisissez un préréglage, enregistrez un raccourci ou saisissez une commande shell. En mode normal, l’AU05 déclenche l’action attribuée.'],
      trial: ['Prévisualisez les actions', 'Cliquez sur « Tester » et vérifiez que le bouton affiche « Terminer ». Utilisez l’AU05, son image ou les touches 1 à 3, Espace et ←/→. Sélectionnez une carte à droite pour la modifier. Cliquez sur « Terminer » ou fermez le panneau pour reprendre l’exécution des actions.'],
      device: ['Gérez l’appareil et son autonomie', 'Vérifiez la connexion, le niveau de batterie et le micrologiciel. Réglez les voyants, les délais de veille et de veille profonde, ou gardez l’appareil connecté.'],
      settings: ['Changez la langue et vérifiez les autorisations', 'Dans Réglages → Général → Langue, sélectionnez le français, l’anglais, le chinois simplifié ou la langue du système. Vous pouvez aussi vérifier les autorisations, rétablir les raccourcis par défaut ou vérifier les mises à jour.']
    },
    fullShot: 'Voir en taille réelle', shotMissing: 'Capture d’écran indisponible',
    setup: 'Connectez votre AU05', install: 'Installez l’app', connect: 'Connectez l’AU05', grant: 'Autorisez et testez',
    installText: 'Ouvrez le DMG, glissez VibeKey Elements dans Applications puis lancez l’app. Son icône apparaît dans la barre des menus.',
    connectText: 'Branchez le récepteur 2,4 GHz et allumez l’AU05 ou utilisez un câble USB. Si seul le récepteur apparaît, réveillez l’appareil.',
    grantText: 'Autorisez la surveillance de l’entrée et l’accessibilité. Ouvrez le panneau de la barre des menus, choisissez « Tester », puis appuyez sur une touche de l’AU05.',
    note: 'Gratuit et open source · Notarisé par Apple', guide: 'Guide (EN)', notes: 'Versions'
  }
}

function stored(key) {
  try { return localStorage.getItem('vibekey.' + key) } catch { return null }
}
function remember(key, value) {
  try { localStorage.setItem('vibekey.' + key, value) } catch {}
}

const params = new URLSearchParams(location.search)
const languages = Object.keys(copy)
const preferred = (navigator.languages || [navigator.language]).map(value => value.split('-')[0]).find(value => languages.includes(value))
let lang = [params.get('lang'), stored('language'), preferred, 'en'].find(value => languages.includes(value))
const system = matchMedia('(prefers-color-scheme: dark)')
const modes = ['system', 'light', 'dark']
let theme = modes.includes(root.dataset.theme) ? root.dataset.theme : 'system'
let view = 'map'
const shot = $('#shot')
const fullShot = $('#full-shot')
const demo = $('#demo')
const hardware = $('.hardware')
const feedback = $('#feedback')
const hotspots = all('[data-control]')
const dial = $('.dial')
const longPressMs = 200

function screenshotAvailable(available) {
  shot.hidden = !available
  fullShot.hidden = !available
  $('#shot-missing').hidden = available
}
shot.addEventListener('load', () => screenshotAvailable(true))
shot.addEventListener('error', () => screenshotAvailable(false))

function renderPanel() {
  const dark = theme === 'dark' || (theme === 'system' && system.matches)
  root.dataset.theme = dark ? 'dark' : 'light'
  const t = copy[lang]
  const filename = 'images/' + lang + (dark ? '-dark' : '') + (view === 'map' ? '' : '-' + view) + '.webp'
  if (shot.getAttribute('src') !== filename) {
    shot.src = filename
    fullShot.href = filename
  }
  if (shot.complete) screenshotAvailable(shot.naturalWidth > 0)
  shot.alt = 'VibeKey Elements · ' + t[view]
  const [title, description] = t.descriptions[view]
  $('#view-title').textContent = title
  $('#view-description').textContent = description
  all('[data-view]').forEach(button => button.setAttribute('aria-pressed', button.dataset.view === view))
  all('[data-mode]').forEach(button => button.setAttribute('aria-pressed', button.dataset.mode === theme))
}

function mappings(t) {
  return { k1: 'Fn', k2: t.returnKey, k3: t.erase, dial: '⌥⌘A', left: t.down, right: t.up }
}

function translate() {
  const t = copy[lang]
  document.title = t.page
  root.lang = lang === 'zh' ? 'zh-CN' : lang
  for (const node of all('[data-t]')) node.textContent = t[node.dataset.t]
  $('#language').value = lang
  $('#locale').textContent = t.name
  $('#themes').ariaLabel = t.appearance
  hardware.ariaLabel = t.sample
  $('.modes').ariaLabel = t.views
  all('[data-mode]').forEach((button, i) => {
    button.ariaLabel = t.themes[i]
    button.title = t.themes[i]
  })
  const actions = mappings(t)
  for (const button of hotspots) {
    const control = button.dataset.control
    const name = control === 'dial' ? t.dialPress : control.toUpperCase()
    button.ariaLabel = control === 'k2'
      ? [name, t.tap + ' ' + actions.k2, t.hold + ' ' + t.paste].join(', ')
      : [name, actions[control]].join(', ')
  }
  const guide = lang === 'zh' ? 'guide-zh.md' : 'guide.md'
  if (location.protocol === 'file:') {
    $('#guide').href = guide
    $('#guide').download = 'VibeKey-' + guide
  } else {
    $('#guide').href = 'https://github.com/patrick-fu/vibekey-elements/blob/main/docs/' + guide
  }
  hint()
  renderPanel()
}

$('#language').addEventListener('change', event => {
  lang = event.target.value
  remember('language', lang)
  if (params.has('lang') && location.protocol !== 'file:') {
    params.set('lang', lang)
    history.replaceState(null, '', '?' + params + location.hash)
  }
  translate()
})

system.addEventListener('change', renderPanel)
for (const button of all('[data-mode]')) {
  button.addEventListener('click', () => {
    theme = button.dataset.mode
    remember('theme', theme)
    renderPanel()
  })
}
for (const button of all('[data-view]')) {
  button.addEventListener('click', () => {
    view = button.dataset.view
    renderPanel()
  })
}

let clearResult
let activeControl
function hint() {
  clearTimeout(clearResult)
  delete demo.dataset.active
  if (activeControl) {
    for (const node of activeControl) delete node.dataset.active
    activeControl = null
  }
  feedback.textContent = copy[lang].hint
}
function report(control, held = false) {
  const t = copy[lang]
  const actions = mappings(t)
  const gestures = { dial: t.dialPress, left: t.left, right: t.right }
  const name = gestures[control] ?? control.toUpperCase() + ' · ' + (held ? t.hold : t.tap)
  if (demo.dataset.active !== control) {
    hint()
    activeControl = all('[data-control="' + control + '"], [data-for="' + control + '"]')
    for (const node of activeControl) node.dataset.active = ''
    demo.dataset.active = control
  }
  const result = name + ' → ' + (held ? t.paste : actions[control])
  if (feedback.textContent !== result) feedback.textContent = result
  clearTimeout(clearResult)
  clearResult = setTimeout(hint, 3800)
}

let angle = 0
function rotate(steps) {
  angle += steps * 15
  dial.style.setProperty('--angle', angle + 'deg')
  report(steps < 0 ? 'left' : 'right')
}
$('#left').addEventListener('click', () => rotate(-1))
$('#right').addEventListener('click', () => rotate(1))

for (const button of hotspots) {
  const control = button.dataset.control
  const hasHold = control === 'k2'
  let press

  function activateHold() {
    press.held = true
    report(control, true)
  }
  function start(source, x, y) {
    if (press) return
    press = {source, x, y, started: performance.now()}
    if (button === dial && x !== undefined) {
      const bounds = dial.getBoundingClientRect()
      press.cx = bounds.left + bounds.width / 2
      press.cy = bounds.top + bounds.height / 2
      press.linear = Math.hypot(x - press.cx, y - press.cy) < bounds.width * .24
    }
    button.dataset.down = ''
    if (hasHold) press.timer = setTimeout(activateHold, longPressMs)
    if (!hasHold && button !== dial) report(control)
  }
  function finish(source, cancelled = false) {
    if (!press || source !== press.source) return
    clearTimeout(press.timer)
    if (!cancelled && !press.held && hasHold) {
      if (performance.now() - press.started >= longPressMs) activateHold()
      else report(control)
    }
    if (!cancelled && !press.turned && button === dial) report(control)
    press = null
    delete button.dataset.down
    delete button.dataset.drag
  }

  button.addEventListener('pointerdown', event => {
    if (event.button !== 0 || press) return
    button.setPointerCapture(event.pointerId)
    start(event.pointerId, event.clientX, event.clientY)
  })
  button.addEventListener('pointerup', event => finish(event.pointerId))
  for (const type of ['lostpointercapture', 'pointercancel']) {
    button.addEventListener(type, event => finish(event.pointerId, true))
  }
  button.addEventListener('contextmenu', event => event.preventDefault())
  button.addEventListener('keydown', event => {
    if (button === dial && (event.key === 'ArrowLeft' || event.key === 'ArrowRight')) {
      event.preventDefault()
      rotate(event.key === 'ArrowLeft' ? -1 : 1)
    } else if (event.key === 'Enter' || event.key === ' ') {
      event.preventDefault()
      if (!event.repeat) start(event.key)
    }
  })
  button.addEventListener('keyup', event => finish(event.key))
  const cancel = () => { if (press) finish(press.source, true) }
  button.addEventListener('blur', cancel)
  window.addEventListener('blur', cancel)
  button.addEventListener('click', event => {
    if (event.detail === 0 && !press) report(control)
  })

  if (button !== dial) continue
  button.addEventListener('pointermove', event => {
    if (!press || event.pointerId !== press.source) return
    const dx = event.clientX - press.x
    const dy = event.clientY - press.y
    let distance
    if (press.linear) {
      distance = Math.abs(dx) >= Math.abs(dy) ? dx : -dy
    } else {
      const from = Math.atan2(press.y - press.cy, press.x - press.cx)
      const to = Math.atan2(event.clientY - press.cy, event.clientX - press.cx)
      const delta = Math.atan2(Math.sin(to - from), Math.cos(to - from))
      distance = delta * Math.hypot(press.x - press.cx, press.y - press.cy)
    }
    if (Math.abs(distance) < 8) return
    press.turned = true
    press.x = event.clientX
    press.y = event.clientY
    button.dataset.drag = ''
    rotate(Math.sign(distance) * Math.max(1, Math.round(Math.abs(distance) / 12)))
  })
}

translate()
