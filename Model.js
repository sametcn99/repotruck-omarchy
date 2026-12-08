.pragma library

function json(raw) {
  if (raw.length > 8 * 1024 * 1024) return null
  try {
    return JSON.parse(raw)
  } catch (_) {
    return null
  }
}

function rows(raw) {
  return raw.filter(row => row && typeof row.key === "string" && row.key.length <= 260)
}

function attention(repo) {
  return repo.missing === true || repo.dirty === true || repo.ahead > 0 || repo.behind > 0
}

function githubRepoUrl(input, enterpriseHost) {
  const url = input.trim()
  const match = /^git@([a-z0-9.-]+):([^\s?#]+)$/i.exec(url)
    || /^(?:(?:https?|git):\/\/|ssh:\/\/(?:git@)?)?([a-z0-9.-]+)(?::[0-9]+)?\/([^\s?#]+)(?:[?#][^\s]*)?$/i.exec(url)
  if (!match) return null

  const host = match[1].toLowerCase()
  if (host !== "github.com" && host !== enterpriseHost) return null

  const repoPath = /^([a-z0-9](?:[a-z0-9-]{0,37}[a-z0-9])?)\/([a-z0-9][a-z0-9._-]*)\/*$/i.exec(match[2])
  if (!repoPath) return null
  const owner = repoPath[1]
  const name = repoPath[2].replace(/\.git$/, "")
  const key = owner + "/" + name
  return { host, key: key.toLowerCase(), url: "https://" + host + "/" + owner + "/" + repoPath[2] }
}

function matching(repos, pinned, filter, query) {
  const term = query.trim().toLowerCase()
  return repos.filter(repo => {
    if (filter === "attention" && !attention(repo)) return false
    if (filter === "pinned" && !pinned.includes(repo.key.toLowerCase())) return false
    const aliases = Array.isArray(repo.aliases) ? repo.aliases.join(" ") : ""
    return (repo.key + " " + (repo.relativePath || "") + " " + aliases).toLowerCase().includes(term)
  })
}

function localPath(root, repo) {
  if (!repo || typeof repo.relativePath !== "string" || !root.startsWith("/")) return ""
  const parts = repo.relativePath.split("/")
  if (parts.some(part => !part || part === "." || part === "..")) return ""
  return root.replace(/\/+$/, "") + "/" + repo.relativePath
}
