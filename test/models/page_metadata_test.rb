require 'test_helper'

class PageMetadataTest < ActiveSupport::TestCase
  test 'topic descriptions include complete sentences and never break at ordinal dates' do
    {
      '/prazniki/novo-leto/' => 'Ponedeljek, 4. januarja, bo delovni dan.',
      '/prazniki/praznik-dela/' => 'Prvi in drugi maj 2027 bosta v Sloveniji v soboto in nedeljo.',
      '/prazniki/advent/' => 'še 5., 12. in 19. decembra.'
    }.each do |path, expected|
      page = Page.find_by!(path: path)
      description = PageMetadata.description(page, year: 2027)
      assert_includes description, expected
      refute_match(/\d\.\z/, description)
    end
  end
end
