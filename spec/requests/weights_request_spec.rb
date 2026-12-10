# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Weights', type: :request do
  let(:invalid_attributes) { attributes_for(:weight, value: nil) }
  let(:valid_attributes) { attributes_for(:weight) }
  let(:weight) { create(:weight, user: user) }
  let(:user) { create(:user) }

  before do
    sign_in user
  end

  describe 'GET /new' do
    it 'renders a successful response' do
      get '/weights/new'
      expect(response).to be_successful
    end

    it 'opens on the day picked in the dashboard week' do
      get new_weight_path(date: 3.days.ago.to_date.iso8601)

      assert_select %(input[name="weight[weight_date]"][value="#{3.days.ago.to_date.iso8601}"])
    end
  end

  describe 'GET /index' do
    it 'renders a successful response and lists weights' do
      weight_record = create(:weight, user: user, weight_date: Date.current)
      get weights_path
      expect(response).to be_successful
      expect(response.body).to include(weight_record.value.to_i.to_s)
    end

    it 'shows the change since the previous weigh-in' do
      create(:weight, user: user, value: 72.4, weight_date: Date.current - 3)
      create(:weight, user: user, value: 71.6, weight_date: Date.current)

      get weights_path

      expect(response.body).to include('−0.8 kg')
    end

    it 'invites the first weigh-in when there are none' do
      get weights_path

      expect(response.body).to include(I18n.t('weight.list.empty_title'))
    end

    it 'shows weights saved in another unit in the preferred unit' do
      create(:weight, user: user, value: 154.32, weight_unit: Units::WEIGHTS::LBS)
      get weights_path
      expect(response.body).to include('70 kg')
    end
  end

  describe 'POST /create' do
    context 'with valid parameters' do
      it 'creates a new Weight' do
        expect do
          post weights_url, params: { weight: valid_attributes }
        end.to change(Weight, :count).by(1)
      end

      it 'saves the unit chosen for the weight' do
        post weights_url, params: { weight: valid_attributes.merge(value: 154.3, weight_unit: Units::WEIGHTS::LBS) }

        expect(Weight.last).to have_attributes(value: 154.3, weight_unit: Units::WEIGHTS::LBS)
      end

      it 'redirects to the created weight' do
        post weights_url, params: { weight: valid_attributes }
        expect(response).to redirect_to(root_path)
      end
    end

    context 'with invalid parameters' do
      it 'does not create a new Weight' do
        expect do
          post weights_url, params: { weight: invalid_attributes }
        end.not_to change(Weight, :count)
      end

      it 'renders the form again with the errors' do
        post weights_url, params: { weight: invalid_attributes }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('id="error_explanation"')
      end
    end
  end
end
