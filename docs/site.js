const $ = selector => document.querySelector(selector)
const all = selector => [...document.querySelectorAll(selector)]
const root = document.documentElement
const copy = {
  zh: {
    name: '中文', page: 'VibeKey Elements · 优篮子 AU05 的 Mac 菜单栏控制器',
    skip: '跳到正文', demo: '在线试按', panel: '菜单栏', start: '开始使用', get: '下载',
    themes: ['跟随系统', '浅色', '深色'], appearance: '外观',
    headline: '三颗键，一枚旋钮', stop: '。',
    lead: '在 Mac 上为优篮子 AU05 自定义快捷键。<br>从菜单栏改键、开关麦克风、调节降噪。',
    download: '下载 Mac 版', hint: '点按、长按或拖动旋钮，试试这组映射',
    sample: '示例映射', dial: '旋钮', left: '左旋', right: '右旋', taps: ['短按', '长按'],
    keys: [['Fn', '按住 Fn'], ['回车', '粘贴 ⌘V'], ['删除 ⌘⌫', '撤销 ⌘Z'], ['⌥⌘A', '按住 播放 / 暂停']], turns: ['向下滚动', '向上滚动'],
    title: '在菜单栏里，<br>配好每一颗键。', views: '面板视图', map: '按键映射', trial: '试按', settings: '设备设置',
    descriptions: {
      '': '点一下当前动作，选预设、录制快捷键或填入 Shell 命令。比如把中键设为短按回车、长按粘贴，转动旋钮就能上下滚动页面。',
      trial: '打开「试按」，按下设备上的键就能看到对应动作。按满 0.2 秒试试长按。预览时不会发送快捷键或执行命令，点「结束」即可恢复。',
      settings: '在主面板开关麦克风，选择四档降噪。点齿轮可调整灯效、待机和休眠时间。即使设备不在手边，也能提前配好按键。'
    },
    setup: '第一次连接 AU05', install: '安装应用', connect: '连接设备', grant: '授权并试按',
    installText: '打开 DMG，把 VibeKey Elements 拖到「应用程序」并启动。菜单栏会出现三颗键和旋钮的图标。',
    connectText: '插入 2.4 GHz 接收器，打开 AU05。也可以用 USB 线连接。若显示「等待设备响应」，请先唤醒设备。',
    grantText: '按提示允许「输入监控」和「辅助功能」。点菜单栏图标，打开「试按」，按一下设备上的键。',
    note: '免费开源 · 已通过 Apple 公证', guide: '命令行指南 (.md)', notes: '版本记录'
  },
  en: {
    name: 'EN', page: 'VibeKey Elements — Ulanzi AU05 controls for Mac',
    skip: 'Skip to content', demo: 'Try it', panel: 'Menu bar', start: 'Get started', get: 'Download',
    themes: ['System', 'Light', 'Dark'], appearance: 'Appearance',
    headline: 'Three keys. One dial', stop: '.',
    lead: 'Give every tap, hold and turn on your Ulanzi AU05 a shortcut. <br>Control the mic and noise reduction from your Mac menu bar.',
    download: 'Download for Mac', hint: 'Try these mappings. Tap, hold or turn the dial.',
    sample: 'Sample mappings', dial: 'Dial', left: 'Turn left', right: 'Turn right', taps: ['Tap', 'Long press'],
    keys: [['Fn', 'Hold Fn'], ['Return', 'Paste ⌘V'], ['Delete ⌘⌫', 'Undo ⌘Z'], ['⌥⌘A', 'Hold Play / Pause']], turns: ['Scroll down', 'Scroll up'],
    title: 'Set it up in<br>the menu bar.', views: 'Panel views', map: 'Key mapping', trial: 'Test', settings: 'Device',
    descriptions: {
      '': 'Click an action to choose a preset, record a shortcut or enter a shell command. Try Return on a tap, Paste on a long press and scrolling on the dial.',
      trial: 'Choose Test and press a key on the AU05. Hold for 0.2 seconds to see its long press action. No shortcuts or commands run until you choose Done or close the panel.',
      settings: 'Switch the mic on or off and choose from four noise reduction levels. Open the gear for lighting and sleep timers. You can edit mappings even with the device unplugged.'
    },
    setup: 'Connect your AU05', install: 'Install the app', connect: 'Plug in the receiver', grant: 'Grant access and test',
    installText: 'Open the DMG, drag VibeKey Elements to Applications and launch it. Look for three keys and a dial in the menu bar.',
    connectText: 'Connect the 2.4 GHz receiver and switch on your AU05, or use a USB cable. Wake the device if you see “Receiver only”.',
    grantText: 'Allow Input Monitoring and Accessibility when prompted. Open the menu bar panel, choose Test and press a key on your AU05.',
    note: 'Free and open source · Notarized by Apple', guide: 'CLI guide (.md)', notes: 'Release notes'
  },
  fr: {
    name: 'FR', page: 'VibeKey Elements — Pilotez votre Ulanzi AU05 sur Mac',
    skip: 'Aller au contenu', demo: 'Essayer', panel: 'Barre des menus', start: 'Premiers pas', get: 'Télécharger',
    themes: ['Système', 'Clair', 'Sombre'], appearance: 'Apparence',
    headline: 'Trois touches. Une molette', stop: '.',
    lead: 'Personnalisez les appuis et les rotations de votre Ulanzi AU05. <br>Réglez le micro et la réduction du bruit dans la barre des menus du Mac.',
    download: 'Télécharger pour Mac', hint: 'Essayez un appui court, un appui long ou tournez la molette',
    sample: 'Exemples de réglages', dial: 'Molette', left: 'Vers la gauche', right: 'Vers la droite', taps: ['Appui court', 'Appui long'],
    keys: [['Fn', 'Maintenir Fn'], ['Entrée', 'Coller ⌘V'], ['Supprimer ⌘⌫', 'Annuler ⌘Z'], ['⌥⌘A', 'Maintenir Lecture / Pause']], turns: ['Défiler vers le bas', 'Défiler vers le haut'],
    title: 'Tout se règle dans la barre des menus.', views: 'Vues du panneau', map: 'Touches', trial: 'Tester', settings: 'Appareil',
    descriptions: {
      '': 'Choisissez une action, enregistrez un raccourci ou saisissez une commande shell. Essayez Entrée pour un appui court, Coller pour un appui long et le défilement avec la molette.',
      trial: 'Choisissez Tester, puis appuyez sur une touche de l’AU05. Maintenez-la 0,2 seconde pour un appui long. Aucun raccourci ni aucune commande ne sera exécuté avant de quitter le test.',
      settings: 'Activez le micro et choisissez parmi quatre niveaux de réduction du bruit. La roue dentée donne accès aux voyants et aux délais de veille. Configurez les touches même hors connexion.'
    },
    setup: 'Connectez votre AU05', install: 'Installez l’app', connect: 'Branchez le récepteur', grant: 'Autorisez et testez',
    installText: 'Ouvrez le DMG, glissez VibeKey Elements dans Applications puis lancez l’app. Son icône apparaît dans la barre des menus.',
    connectText: 'Branchez le récepteur 2,4 GHz et allumez l’AU05 ou utilisez un câble USB. Si seul le récepteur apparaît, réveillez l’appareil.',
    grantText: 'Autorisez la surveillance de l’entrée et l’accessibilité. Dans la barre des menus, choisissez Tester et appuyez sur une touche.',
    note: 'Gratuit et open source · Notarisé par Apple', guide: 'Guide CLI (EN, .md)', notes: 'Versions'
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
const preferred = (navigator.languages || [navigator.language]).map(l => l.split('-')[0]).find(l => languages.includes(l))
let lang = [params.get('lang'), stored('language'), preferred, 'en'].find(l => languages.includes(l))
const system = matchMedia('(prefers-color-scheme: dark)')
const modes = ['system', 'light', 'dark']
let theme = modes.includes(root.dataset.theme) ? root.dataset.theme : 'system'
let view = ''
const feedback = $('#feedback')
const keys = all('[data-control]')
const dial = $('.dial')

function renderPanel() {
  const dark = theme === 'dark' || (theme === 'system' && system.matches)
  root.dataset.theme = dark ? 'dark' : 'light'
  const shot = $('#shot')
  const key = lang + (dark ? '-dark' : '') + (view ? '-' + view : '')
  shot.src = 'images/' + key + '.webp'
  shot.loading = 'eager'
  shot.alt = 'VibeKey Elements · ' + copy[lang][view || 'map']
  const zh = lang === 'zh'
  shot.width = zh ? 920 : 1052
  shot.height = view === 'settings' ? 1220 : (zh ? 996 : 1060) + (view === 'trial' ? 96 : 0)
  $('#explanation').textContent = copy[lang].descriptions[view]
  all('[data-view]').forEach(btn => btn.setAttribute('aria-pressed', btn.dataset.view === view))
  all('[data-mode]').forEach(btn => btn.setAttribute('aria-pressed', btn.dataset.mode === theme))
}

let clearResult
function hint() {
  clearTimeout(clearResult)
  feedback.removeAttribute('data-active')
  feedback.textContent = copy[lang].hint
}
function translate() {
  const t = copy[lang]
  document.title = t.page
  root.lang = lang === 'zh' ? 'zh-CN' : lang
  for (const node of all('[data-t]')) node.innerHTML = t[node.dataset.t]
  $('#language').value = lang
  $('#locale').textContent = t.name
  $('#themes').ariaLabel = t.appearance
  $('.deck').ariaLabel = t.sample
  $('.modes').ariaLabel = t.views
  for (const [id, value] of [['left', t.left], ['right', t.right]]) {
    $('#' + id).title = value
    $('#' + id).ariaLabel = value
  }
  all('[data-mode]').forEach((btn, i) => {
    btn.ariaLabel = t.themes[i]
    btn.title = t.themes[i]
  })
  keys.forEach((btn, i) => {
    btn.ariaLabel = [i === 3 ? t.dial : 'K' + (i + 1), ...t.keys[i].map((text, j) => t.taps[j] + ' ' + text)].join(', ')
  })
  const guide = lang === 'zh' ? 'guide-zh.md' : 'guide.md'
  $('#guide').href = guide
  $('#guide').download = 'VibeKey-' + guide
  hint()
  renderPanel()
}

$('#language').onchange = e => {
  lang = e.target.value
  remember('language', lang)
  if (params.has('lang') && location.protocol !== 'file:') {
    params.set('lang', lang)
    history.replaceState(null, '', '?' + params + location.hash)
  }
  translate()
}
system.addEventListener('change', renderPanel)
for (const button of all('[data-mode]')) button.onclick = () => {
  theme = button.dataset.mode
  remember('theme', theme)
  renderPanel()
}
for (const button of all('[data-view]')) button.onclick = () => {
  view = button.dataset.view
  renderPanel()
}

function report(name, action) {
  feedback.textContent = name + '  →  ' + action
  feedback.dataset.active = ''
  clearTimeout(clearResult)
  clearResult = setTimeout(hint, 3400)
}
let angle = 32
function rotate(steps) {
  const t = copy[lang]
  angle += steps * 15
  dial.style.setProperty('--angle', angle + 'deg')
  report(steps < 0 ? t.left : t.right, t.turns[steps < 0 ? 0 : 1])
}
$('#left').onclick = () => rotate(-1)
$('#right').onclick = () => rotate(1)

keys.forEach((button, i) => {
  let press
  function show(long) {
    const t = copy[lang]
    const name = i === 3 ? t.dial : 'K' + (i + 1)
    report(name + ' · ' + t.taps[+long], t.keys[i][+long])
  }
  function start(source, x, y) {
    if (press) return
    press = {source, x, y, long: false, turned: false}
    if (button === dial && x !== undefined) {
      const bounds = dial.getBoundingClientRect()
      press.center = Math.hypot(x - bounds.left - bounds.width / 2, y - bounds.top - bounds.height * .45) < bounds.width * .21
    }
    button.dataset.down = ''
    press.timer = setTimeout(() => {
      press.long = true
      show(true)
    }, 200)
  }
  function finish(source, cancelled = false) {
    if (!press || source !== press.source) return
    clearTimeout(press.timer)
    if (!cancelled && !press.long && !press.turned) show(false)
    press = null
    delete button.dataset.down
    button.classList.remove('drag')
  }
  button.onpointerdown = e => {
    if (e.button !== 0 || press) return
    button.setPointerCapture(e.pointerId)
    start(e.pointerId, e.clientX, e.clientY)
  }
  button.onpointerup = e => finish(e.pointerId)
  button.onlostpointercapture = button.onpointercancel = e => finish(e.pointerId, true)
  button.oncontextmenu = e => e.preventDefault()
  button.onkeydown = e => {
    if (button === dial && ['ArrowLeft', 'ArrowRight'].includes(e.key)) {
      e.preventDefault()
      rotate(e.key === 'ArrowLeft' ? -1 : 1)
    } else if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault()
      if (!e.repeat) start(e.key)
    }
  }
  button.onkeyup = e => finish(e.key)
  const cancel = () => { if (press) finish(press.source, true) }
  button.onblur = cancel
  window.addEventListener('blur', cancel)
  button.onclick = e => { if (e.detail === 0 && !press) show(false) }
  if (button !== dial) return
  button.onpointermove = e => {
    if (!press || e.pointerId !== press.source) return
    const dx = e.clientX - press.x
    const dy = e.clientY - press.y
    const bounds = dial.getBoundingClientRect()
    const x = press.x - (bounds.left + bounds.width / 2)
    const y = press.y - (bounds.top + bounds.height * .45)
    const radius = Math.hypot(x, y)
    const distance = !press.center && radius > bounds.width * .1
      ? (x * dy - y * dx) / radius
      : (Math.abs(dx) >= Math.abs(dy) ? dx : -dy)
    if (Math.abs(distance) < Math.min(7, bounds.width * .07)) return
    clearTimeout(press.timer)
    press.turned = true
    press.x = e.clientX
    press.y = e.clientY
    dial.classList.add('drag')
    rotate(Math.sign(distance) * Math.max(1, Math.round(Math.abs(distance) / 10)))
  }
})
translate()
