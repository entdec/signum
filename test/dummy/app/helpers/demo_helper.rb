module DemoHelper
  # A method's source, read from its file, so the page shows the code that runs
  def method_source(klass, name)
    file, line = klass.instance_method(name).source_location
    lines = File.readlines(file).drop(line - 1)
    indent = lines.first[/\A */]
    last = lines.index { |l| l.rstrip == "#{indent}end" }
    lines.first(last + 1).map { |l| l.delete_prefix(indent) }.join
  end
end
