return {
  name = "django_runserver",
  category = "dev",
  mode = "detect",
  programs = { "Python", "python3", "python" },
  requires_dir = true,
  summary = "Resumes Django `manage.py runserver` (handles macOS Xcode `Python` argv0 via `run`)",
  security_notes = "Requires `dir`. Set `overrides.django_runserver.process_name = 'python3'` on Linux if needed.",
  build = function(ctx)
    local target_dir = (ctx.opts and ctx.opts.dir) or ctx.dir
    if not target_dir then
      return nil, "django_runserver requires `dir` (set global `dir` or `overrides.django_runserver.dir`)"
    end
    local proc = (ctx.opts and ctx.opts.process_name) or "Python"
    local run_bin = (ctx.opts and ctx.opts.run_bin) or "python3"
    return {
      command = { proc, "manage.py", "runserver" },
      run = { run_bin, "manage.py", "runserver" },
      dir = target_dir,
      detect = true,
    }
  end,
}
