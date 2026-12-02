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
    data = bulk_client_data(clients.map(&:id))

    clients.map do |client|
      {
        client:,
        recent_weight: data[:weights][client.id],
        recent_workout: data[:workouts][client.id],
        active_diet: data[:diets][client.id],
        active_workout_plan: data[:plans][client.id]
      }
    end
  end

  def bulk_client_data(client_ids)
    {
      weights: latest_by_client(Weight.where(user_id: client_ids), :weight_date),
      workouts: latest_by_client(Workout.where(user_id: client_ids), :workout_date),
      diets: active_diets_by_client(client_ids),
      plans: active_plans_by_client(client_ids)
    }
  end

  def active_diets_by_client(client_ids)
    latest_by_client(
      Diet.where(user_id: client_ids, nutritionist: @professional)
          .where('start_date <= ? AND end_date >= ?', Date.current, Date.current),
      :start_date
    )
  end

  def active_plans_by_client(client_ids)
    latest_by_client(
      WorkoutPlan.where(user_id: client_ids, physical_educator: @professional)
                 .where('start_date <= ? AND end_date >= ?', Date.current, Date.current),
      :start_date
    )
  end

  def latest_by_client(relation, date_column)
    records = relation.order(date_column => :desc).to_a
    records.group_by(&:user_id).transform_values(&:first)
  end
end
