# frozen_string_literal: true

class ProfessionalDashboardDataService
  def initialize(professional)
    @professional = professional
  end

  def call
    clients = assigned_clients

    {
      clients:,
      client_count: clients.count,
      active_plans_count: active_plans_for(clients).count,
      client_summaries: client_summaries(clients)
    }
  end

  private

  def assigned_clients
    relation = if @professional.valid_nutritionist?
                 @professional.nutritionist_clients
               elsif @professional.valid_physical_educator?
                 @professional.physical_educator_clients
               else
                 User.none
               end

    relation.to_a.uniq(&:id).sort_by { |client| client.name.to_s }
  end

  def active_plans_for(clients)
    if @professional.valid_nutritionist?
      Diet.where(user_id: clients.map(&:id), nutritionist: @professional)
          .where('start_date <= ? AND end_date >= ?', Date.current, Date.current)
    elsif @professional.valid_physical_educator?
      WorkoutPlan.where(user_id: clients.map(&:id), physical_educator: @professional)
                 .where('start_date <= ? AND end_date >= ?', Date.current, Date.current)
    else
      Diet.none
    end
  end

  def client_summaries(clients)
    clients.map do |client|
      {
        client:,
        recent_weight: client.weights.order(weight_date: :desc).first,
        recent_workout: client.workouts.order(workout_date: :desc).first,
        active_diet: active_diet_for(client),
        active_workout_plan: active_workout_plan_for(client)
      }
    end
  end

  def active_diet_for(client)
    return unless @professional.valid_nutritionist?

    Diet.where(user: client, nutritionist: @professional)
        .where('start_date <= ? AND end_date >= ?', Date.current, Date.current)
        .order(start_date: :desc)
        .first
  end

  def active_workout_plan_for(client)
    return unless @professional.valid_physical_educator?

    WorkoutPlan.where(user: client, physical_educator: @professional)
               .where('start_date <= ? AND end_date >= ?', Date.current, Date.current)
               .order(start_date: :desc)
               .first
  end
end
