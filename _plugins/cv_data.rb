# frozen_string_literal: true

# The pinned al_folio_cv gem renders RenderCV data from `site.data.cv` only.
# Allow a CV page to select another RenderCV data file in `_data/` with:
#
#   cv_data: aviation_cv
#
# The chosen data is swapped in while that page renders and restored
# afterwards, so multiple RenderCV pages can coexist on the site.
module SiteMultiCv
  SAVED_CV_DATA = {}

  def self.dataset(site, name)
    data = site.data[name.to_s]
    data.is_a?(Hash) && data.key?("cv") ? data : nil
  end

  # Adapt RenderCV fields to the shapes expected by al_folio_cv's Liquid templates.
  def self.normalize!(dataset)
    cv = dataset["cv"]
    return unless cv.is_a?(Hash)

    if cv["phone"].is_a?(Array)
      cv["phone"] = cv["phone"].join(" / ")
    end

    sections = cv["sections"]
    return unless sections.is_a?(Hash)

    skills = sections["Skills"]
    return unless skills.is_a?(Array)

    skills.each do |entry|
      next unless entry.is_a?(Hash)

      entry["name"] ||= entry["label"]
      entry["keywords"] ||= [entry["details"]] if entry["details"].is_a?(String)
    end
  end

  Jekyll::Hooks.register :site, :post_read do |site|
    site.data.each_value do |data|
      next unless data.is_a?(Hash) && data["cv"].is_a?(Hash)

      normalize!(data)
    end
  end

  Jekyll::Hooks.register :pages, :pre_render do |page, _payload|
    next unless page.data["layout"] == "cv"

    data_name = page.data["cv_data"]
    next if data_name.nil? || data_name.to_s.empty?

    site = page.site
    dataset = dataset(site, data_name)
    unless dataset
      Jekyll.logger.warn "SiteMultiCv:", "cv_data '#{data_name}' not found in _data; falling back to _data/cv.yml"
      next
    end

    SAVED_CV_DATA[page.path] = site.data["cv"]
    site.data["cv"] = dataset
  end

  Jekyll::Hooks.register :pages, :post_render do |page|
    saved = SAVED_CV_DATA.delete(page.path)
    page.site.data["cv"] = saved unless saved.nil?
  end
end
