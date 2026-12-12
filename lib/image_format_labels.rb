# frozen_string_literal: true
# Translate presentation labels; MIME types, extensions and media URLs stay intact.
module ImageFormatLabels
  # Never globally rewrite a file format. A download button can say
  # »Prenesi sliko« while upload requirements, print guidance, source
  # credits, metadata and MIME types need to preserve the actual format.
  REPLACEMENTS = {
    "Prenesi WebP" => "Prenesi sliko",
    "Štiri predloge PDF in WebP." => "Štiri predloge v formatih PDF in WebP.",
    "štiri predloge v PDF in WebP" => "štiri predloge v formatih PDF in WebP"
  }.freeze
  def self.localize(text)
    REPLACEMENTS.reduce(text) { |copy, (source, label)| copy.gsub(source, label) }
  end
  def self.rewrite!(directory)
    Dir.glob(File.join(directory, "**/*.html")).each do |path|
      source = File.read(path)
      localized = localize(source)
      File.write(path, localized) unless localized == source
    end
  end
end
