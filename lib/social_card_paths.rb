require 'fileutils'
require 'set'

module SocialCardPaths
  # A fresh database can give an unchanged page a new updated_at and PNG key.
  # Keep the published URL only if the same page rendered byte-for-byte alike.
  def self.reuse_identical(site, documents)
    keep = documents.keys.to_set
    documents.each do |name, files|
      next unless name.match?(%r{\Adruzabno/pages/\d+/[0-9a-f]{20}\.png\z})

      rendered = site.join(name)
      previous = rendered.dirname.glob('*.png').find do |candidate|
        candidate.basename.to_s.match?(/\A[0-9a-f]{20}\.png\z/) &&
          !documents.key?(candidate.relative_path_from(site).to_s) &&
          FileUtils.compare_file(candidate, rendered)
      end
      next unless previous

      stable = previous.relative_path_from(site).to_s
      files.each do |file|
        html = File.binread(file)
        unless html.gsub!("https://koledar365.si/#{name}", "https://koledar365.si/#{stable}")
          raise "Missing social card reference in #{file}"
        end
        File.binwrite(file, html)
      end
      keep.delete(name)
      keep.add(stable)
    end
    keep
  end
end
