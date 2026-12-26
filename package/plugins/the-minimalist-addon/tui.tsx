/** @jsxImportSource @opentui/solid */
import { TextRenderable } from "@opentui/core"
import { Plugin } from "@opencode/plugin/tui"
import { Show } from "solid-js"

// ── Home greeting — customize these constants ─────────────────────────────
const NAME = "Astrid"
const EMOJIS = ["🦄", "💜", "👋"]
const DIPLOMA_CHANCE = 0.25

function pick<T>(items: T[]): T {
  return items[Math.floor(Math.random() * items.length)]!
}

const BUCKETS: { from: number; to: number; lines: string[] }[] = [
  { from: 5, to: 9, lines: ["Good morning", "Rise and shine", "Fresh day, fresh terminal"] },
  { from: 9, to: 12, lines: ["Morning power hours", "Go get 'em", "Focused mode: activated"] },
  { from: 12, to: 14, lines: ["Midday checkpoint", "Hope you remembered lunch"] },
  { from: 14, to: 18, lines: ["Good afternoon", "Afternoon momentum", "Still going strong"] },
  { from: 18, to: 22, lines: ["Good evening", "Evening coding session", "Golden hour, golden code"] },
  { from: 22, to: 24, lines: ["Night owl detected", "Burning the midnight code"] },
  { from: 0, to: 5, lines: ["The terminal never sleeps", "Late night thoughts, late night code"] },
]

const DIPLOMA = [
  "How's the diploma project going?",
  "Diploma check-in: magic or chaos today?",
  "Any diploma breakthroughs yet?",
]

function greeting() {
  const hour = new Date().getHours()
  const emoji = pick(EMOJIS)
  if (Math.random() < DIPLOMA_CHANCE) return `${emoji} ${pick(DIPLOMA)}`
  const bucket = BUCKETS.find((b) => hour >= b.from && hour < b.to) ?? BUCKETS[0]!
  return `${emoji} ${pick(bucket.lines)}, ${NAME}`
}

function SessionVersion(props: { context: Plugin.Context; sessionID?: string }) {
  const ctx = props.context
  return (
    <Show when={props.sessionID}>
      <text id="astrid.session.version" fg={ctx.theme.text.muted} wrapMode="none" flexShrink={0}>
        • OpenCode {ctx.app.version}
      </text>
    </Show>
  )
}

function HomeFooter(props: { context: Plugin.Context }) {
  const ctx = props.context
  const directory = () => {
    const dir = ctx.location?.directory ?? ctx.data.location.default()?.directory
    return dir ? ctx.ui.format.path(dir) : ""
  }
  const shortcut = (id: string) => ctx.keymap.shortcuts(id)[0] ?? ""
  return (
    <box
      width="100%"
      paddingTop={1}
      paddingBottom={1}
      paddingLeft={2}
      paddingRight={2}
      flexDirection="row"
      flexShrink={0}
      gap={2}
    >
      <box flexGrow={1} flexShrink={1} flexDirection="row" gap={2} minWidth={0}>
        <Show when={directory()}>
          <text fg={ctx.theme.text.muted} wrapMode="none" truncate>
            {directory()}
          </text>
        </Show>
      </box>
      <box gap={2} flexDirection="row" flexShrink={0}>
        <text fg={ctx.theme.text.muted} wrapMode="none">
          {shortcut("agent.cycle")} agents
        </text>
        <text fg={ctx.theme.text.muted} wrapMode="none">
          {shortcut("command.palette.show")} commands
        </text>
      </box>
      <box flexShrink={0}>
        <text fg={ctx.theme.text.muted} wrapMode="none">
          {ctx.app.version}
        </text>
      </box>
    </box>
  )
}

type Node = {
  cls: string
  id: string
  z: number
  visible: boolean
  layout?: unknown
  text?: string
  children?: Node[]
}

function dumpTree(root: any): Node {
  const node = (n: any): Node => {
    const out: Node = {
      cls: n?.constructor?.name ?? typeof n,
      id: n?.id ?? "",
      z: n?.zIndex ?? 0,
      visible: n?.visible ?? true,
      layout: typeof n?.getLayout === "function" ? n.getLayout() : undefined,
    }
    if (typeof n?.plainText === "string" && n.plainText) out.text = n.plainText
    if (typeof n?.getChildren === "function") {
      const children = n.getChildren().filter((c: any) => !c?.isDestroyed)
      if (children.length) out.children = children.map(node)
    }
    return out
  }
  return node(root)
}

const BLANK_BORDER = {
  topLeft: "",
  bottomLeft: "",
  vertical: " ",
  topRight: "",
  bottomRight: "",
  horizontal: " ",
  bottomT: "",
  topT: "",
  cross: "",
  leftT: "",
  rightT: "",
}

function dimTextSubtree(node: any, color: any) {
  const stack: any[] = [node]
  while (stack.length > 0) {
    const current = stack.pop()
    if (!current || current.isDestroyed) continue
    if (
      "fg" in current &&
      typeof current.fg?.equals === "function" &&
      typeof current.plainText === "string" &&
      current.plainText.trim().length > 0 &&
      !current.fg.equals(color)
    ) {
      current.fg = color
    }
    if (typeof current.textNode !== "undefined") {
      const root = current.textNode
      const spans: any[] = []
      const add = (parent: any) => {
        for (const child of parent?.children ?? []) if (child && typeof child !== "string") spans.push(child)
      }
      add(root)
      while (spans.length > 0) {
        const span = spans.pop()
        if (!span.fg || !span.fg.equals?.(color)) span.fg = color
        add(span)
      }
    }
    for (const child of current.getChildren?.() ?? []) stack.push(child)
  }
}

function dimPeripheralText(context: Plugin.Context, renderer: any) {
  const color = context.theme.text.muted
  const stack: any[] = [renderer.root]
  while (stack.length > 0) {
    const node = stack.pop()
    if (!node || node.isDestroyed) continue

    // Right-hand session sidebar (width 42, anchored to the right edge).
    const screenW = renderer.width ?? renderer.terminalWidth ?? 0
    if (
      typeof node.width === "number" &&
      node.width === 42 &&
      node.height >= 10 &&
      screenW > 0 &&
      node.screenX >= screenW - 43
    ) {
      dimTextSubtree(node, color)
      continue
    }

    if (node.id === "astrid.session.version" && node.parent) {
      dimTextSubtree(node.parent, color)
      continue
    }

    // Prompt metadata row (Build / auto / model / provider), directly after the textarea.
    if (node.constructor?.name === "TextareaRenderable" && node.parent) {
      const siblings = node.parent.getChildren?.() ?? []
      const index = siblings.indexOf(node)
      if (index !== -1) {
        for (const sibling of siblings.slice(index + 1)) {
          if (sibling && !sibling.isDestroyed) dimTextSubtree(sibling, color)
        }
      }
    }

    for (const child of node.getChildren?.() ?? []) stack.push(child)
  }
}

function enforceWindowBackground(renderer: any, baseBg: any) {
  const screenW = renderer.width ?? renderer.terminalWidth ?? 0
  const stack: any[] = [renderer.root]
  while (stack.length > 0) {
    const node = stack.pop()
    if (!node || node.isDestroyed) continue
    const name = node.constructor?.name
    if (name === "TabPulseRenderable" || name === "TitleShimmerRenderable") {
      try {
        if (name === "TabPulseRenderable") node.backgroundColor = baseBg
        else node.backdrop = baseBg
      } catch {
        // ignore during rebuilds
      }
    }
    // Top session tabs (active and inactive) must match the window background.
    if (
      typeof node.width === "number" &&
      typeof node.height === "number" &&
      node.width > 0 &&
      node.height === 1 &&
      node.screenY === 0 &&
      "backgroundColor" in node &&
      node.parent?.height === 1 &&
      node.parent?.screenY === 0 &&
      (node.parent?.parent?.height ?? 0) > 1
    ) {
      if (typeof node.backgroundColor?.equals === "function" && !node.backgroundColor.equals(baseBg)) {
        node.backgroundColor = baseBg
      }
    }
    // Prompt composer inner background (was a lighter stripe at the bottom).
    if (name === "TextareaRenderable" && node.parent && "backgroundColor" in node.parent) {
      try {
        if (typeof node.parent.backgroundColor?.equals === "function" && !node.parent.backgroundColor.equals(baseBg)) {
          node.parent.backgroundColor = baseBg
        }
      } catch {
        // ignore during rebuilds
      }
    }
    // Right-hand sidebar background.
    if (
      typeof node.width === "number" &&
      node.width === 42 &&
      node.height >= 10 &&
      screenW > 0 &&
      node.screenX >= screenW - 43 &&
      "backgroundColor" in node &&
      typeof node.backgroundColor?.equals === "function" &&
      !node.backgroundColor.equals(baseBg)
    ) {
      node.backgroundColor = baseBg
    }
    for (const child of node.getChildren?.() ?? []) stack.push(child)
  }
}

function stripVerticalChrome(renderer: any) {
  const stack: any[] = [renderer.root]
  while (stack.length > 0) {
    const node = stack.pop()
    if (!node || node.isDestroyed) continue
    const border = node.border
    if (Array.isArray(border) && (border.includes("left") || border.includes("right"))) {
      if (node.customBorderChars?.vertical !== " ") node.customBorderChars = BLANK_BORDER
    }
    if (node.plainText === "┃" && "content" in node) {
      try {
        node.content = " "
      } catch {
        // text node may be read-only while rebuilding
      }
    }
    for (const child of node.getChildren?.() ?? []) stack.push(child)
  }
}

function hexColor(color: any) {
  const ints = typeof color?.toInts === "function" ? color.toInts() : [0, 0, 0]
  return (
    "#" +
    ints
      .slice(0, 3)
      .map((value: number) =>
        Math.max(0, Math.min(255, Math.round(value))).toString(16).padStart(2, "0"),
      )
      .join("")
  )
}

// Keep the host terminal's window chrome (e.g. Ghostty's titlebar/tabs) on the same
// background as the TUI. OpenTUI only paints cells, so without OSC 11 the terminal
// keeps its own configured background and the titlebar looks lighter than the app.
function syncTerminalBackground(context: Plugin.Context) {
  let last = ""
  const apply = () => {
    const hex = hexColor(context.theme.background.base)
    if (hex === last) return
    last = hex
    if (!process.stdout.isTTY) return
    try {
      process.stdout.write(`\x1b]11;${hex}\x1b\\`)
    } catch {
      // terminal may be tearing down
    }
  }
  apply()
  const timer = setInterval(apply, 100)
  return () => {
    clearInterval(timer)
    if (!process.stdout.isTTY) return
    try {
      process.stdout.write("\x1b]111\x1b\\")
    } catch {
      // terminal may already be gone
    }
  }
}

function startHomePatcher(context: Plugin.Context) {
  const renderer: any = context.renderer
  const patchedPrompts = new WeakSet<object>()
  let greetingNode: TextRenderable | undefined
  let greetingText = ""
  let dumped = false
  const debugPath = process.env.ASTRID_VISUAL_DEBUG_PATH

  const findPromptBox = () => {
    const queue: any[] = [renderer.root]
    while (queue.length > 0) {
      const node = queue.shift()
      if (!node || node.isDestroyed) continue
      if (node.zIndex === 1000) return node
      for (const child of node.getChildren?.() ?? []) queue.push(child)
    }
  }

  const hasLogoGlyphs = (node: any) => {
    let count = 0
    const stack: any[] = [node]
    while (stack.length > 0) {
      const current = stack.pop()
      if (!current || current.isDestroyed) continue
      if (typeof current.plainText === "string" && /[█▀▄]/.test(current.plainText)) count++
      for (const child of current.getChildren?.() ?? []) stack.push(child)
    }
    return count >= 8
  }

  const hideHomePromptFooter = (promptBox: any) => {
    const stack: any[] = [...(promptBox.getChildren?.() ?? [])]
    let location: any
    while (stack.length > 0) {
      const current = stack.pop()
      if (!current || current.isDestroyed) continue
      if (current.id === "prompt.footer.location") {
        location = current
        break
      }
      for (const child of current.getChildren?.() ?? []) stack.push(child)
    }
    if (!location) return
    // promptBox > anchor box (contains textarea + footer) > footer row > ... > location
    let anchor = location
    while (anchor?.parent && anchor.parent !== promptBox) anchor = anchor.parent
    if (!anchor || anchor === promptBox || anchor.isDestroyed) return
    if (!anchor.visible) anchor.visible = true
    if (anchor.height === 0) anchor.height = "auto"
    let footerRow = location
    while (footerRow?.parent && footerRow.parent !== anchor) footerRow = footerRow.parent
    if (!footerRow || footerRow === anchor || footerRow.parent !== anchor || footerRow.isDestroyed) return
    if (footerRow.visible) footerRow.visible = false
    if (typeof footerRow.height === "number" && footerRow.height > 0) footerRow.height = 0
  }

  const applyHomeChrome = (promptBox: any) => {
    const root = promptBox.parent
    if (!root) return
    if (!patchedPrompts.has(promptBox)) {
      patchedPrompts.add(promptBox)
      promptBox.position = "absolute"
      promptBox.bottom = 0
      promptBox.left = 0
      promptBox.right = 0
      promptBox.width = "100%"
      promptBox.maxWidth = null
    }
    for (const child of root.getChildren?.() ?? []) {
      if (child === promptBox || child.isDestroyed) continue
      if (hasLogoGlyphs(child)) {
        if (child.visible) child.visible = false
        if (typeof child.height === "number" && child.height > 0) child.height = 0
      }
    }
    hideHomePromptFooter(promptBox)
    return root
  }

  // Runs at the start of every render pass so the stock logo never paints, even for one frame.
  const lifecycleTick = new TextRenderable(renderer, { content: "", width: 0, height: 0, visible: false })
  lifecycleTick.onLifecyclePass = () => {
    try {
      const promptBox = findPromptBox()
      if (promptBox) applyHomeChrome(promptBox)
    } catch {
      // tree may be mid-rebuild
    }
  }
  renderer.registerLifecyclePass(lifecycleTick)

  const patch = () => {
    try {
      if (debugPath && !dumped) {
        dumped = true
        void import("node:fs").then((fs) => {
          try {
            fs.writeFileSync(debugPath, JSON.stringify(dumpTree(renderer.root), null, 2))
          } catch {
            // debug only
          }
        })
      }
      stripVerticalChrome(renderer)
      enforceWindowBackground(renderer, context.theme.background.base)
      dimPeripheralText(context, renderer)
      const promptBox = findPromptBox()
      if (!promptBox) {
        if (greetingNode && !greetingNode.isDestroyed) greetingNode = undefined
        return
      }
      const root = applyHomeChrome(promptBox)
      if (!root) return

      const themeColor = context.theme.text.base
      if (!greetingNode || greetingNode.isDestroyed || greetingNode.parent !== root) {
        if (greetingNode && !greetingNode.isDestroyed) root.remove(greetingNode)
        greetingText = greeting()
        greetingNode = new TextRenderable(renderer, {
          content: greetingText,
          height: 1,
          width: "100%",
          textAlign: "center",
          fg: themeColor,
        })
        root.insertBefore(greetingNode, promptBox)
      } else if (!greetingNode.fg.equals(themeColor)) {
        greetingNode.fg = themeColor
      }
    } catch {
      // Renderer tree can be mid-rebuild; retry on the next tick.
    }
  }

  const timer = setInterval(patch, 100)
  patch()
  return () => {
    clearInterval(timer)
    renderer.unregisterLifecyclePass(lifecycleTick)
    lifecycleTick.destroy()
    if (greetingNode && !greetingNode.isDestroyed) greetingNode.destroy()
  }
}

export default Plugin.define({
  id: "The Minimalist Add-on",
  setup(context) {
    context.ui.slot({
      replace: "sidebar.footer",
      render: () => <box height={0} />,
    })
    context.ui.slot({
      replace: "home.footer",
      render: () => <HomeFooter context={context} />,
    })
    context.ui.slot({
      append: "prompt.footer",
      render: (props) => <SessionVersion context={context} sessionID={props.sessionID} />,
    })
    const stopPatcher = startHomePatcher(context)
    const stopBackground = syncTerminalBackground(context)
    return () => {
      stopPatcher()
      stopBackground()
    }
  },
})
