# frozen_string_literal: true

class DietsController < ApplicationController
  MEAL_FOOD_ATTRIBUTES = %i[id food_name fatsecret_food_id metric_serving_amount calories protein carbs fat
                            metric_serving_unit _destroy].freeze

  before_action :set_diet, only: %i[show edit update destroy]
  before_action :authenticate_user!
  before_action :authorized?, only: %i[show edit update destroy]

  # GET /diets
  def index
    diets = if current_user.valid_nutritionist?
              ::NutritionistDietsQuery.new(current_user, params).call
            else
              ::VisibleDietsQuery.new(current_user).call
            end

    @pagy, @diets = pagy(diets.includes(:user).order(start_date: :desc, created_at: :desc), limit: 20)
  end

  def show; end

  # GET /diets/new
  def new
    target = diet_target
    unless authorized_diet_target?(target)
      redirect_to diets_path, alert: t('diet.unauthorized_create')
      return
    end

    build_diet_for(target)
  end

  def edit; end

  # POST /diets
  def create
    target = diet_target
    unless authorized_diet_target?(target)
      redirect_to diets_path, alert: t('diet.unauthorized_create')
      return
    end

    @diet = target.diets.build(diet_params)
    @diet.nutritionist = current_user

    save_diet
  end

  # PATCH/PUT /diets/1
  def update
    unless params[:user_id].blank? || @diet.user_id == params[:user_id].to_i
      render file: 'public/404.html', status: :unauthorized
      return
    end

    if @diet.update(diet_params)
      flash[:notice] = t('diet.updated')
      redirect_to(root_path)
    else
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /diets/1
  def destroy
    @diet.destroy
    respond_to do |format|
      format.html { redirect_to root_path, notice: t('diet.destroyed') }
      format.json { head :no_content }
    end
  end

  private

  def set_diet
    @diet = ::VisibleDietsQuery.new(current_user).call.find_by(id: params.expect(:id))
    @diet = nil if @diet && params[:user_id].present? && @diet.user_id != params[:user_id].to_i
    return if @diet

    render file: 'public/404.html', status: :unauthorized
  end

  def authorized?
    return false unless @diet

    policy = ::UserDietPolicy.new(current_user, @diet)
    allowed = action_name.in?(%w[show]) ? policy.view? : policy.manage?
    return false if allowed

    render file: 'public/404.html', status: :unauthorized
  end

  def diet_params
    params.require(:diet).permit(
      :start_date, :end_date, :initial_weight, :target_weight, :weight_unit,
      meals_attributes: [
        :id, :schedule, :description, :meal_type, :food_name, :fatsecret_food_id,
        :calories, :protein, :carbs, :fat, :metric_serving_unit, :_destroy,
        { meal_foods_attributes: MEAL_FOOD_ATTRIBUTES }
      ]
    )
  end

  def build_diet_for(target)
    @diet = target.diets.build(nutritionist: current_user, weight_unit: target.weight_unit)
    meal = @diet.meals.build
    meal.meal_foods.build
  end

  def diet_target
    target = User.find_by(id: params[:user_id])
    target ||= current_user if current_user.account_type_admin? && params[:user_id].blank?
    target
  end

  def authorized_diet_target?(target)
    target && ::UserDietPolicy.new(current_user, target.diets.build).create?(target)
  end

  def save_diet
    if @diet.save
      flash[:notice] = t('diet.created')
      redirect_to(root_path)
    else
      render :new, status: :unprocessable_content
    end
  end
end
