# Forecaster partner takes: Justin pastes what a forecaster sent (or their latest headline), with their OK.
class Admin::ForecasterTakesController < Admin::BaseController
  before_action :set_take, only: [ :edit, :update, :destroy ]

  def index
    @takes = ForecasterTake.order(posted_on: :desc, id: :desc).limit(100)
  end

  def new
    last = ForecasterTake.find_by(id: params[:from])
    @take = last ? last.dup.tap { |t| t.assign_attributes(body: "", posted_on: Date.current, published: true) } : ForecasterTake.new(posted_on: Date.current, published: true)
  end

  def create
    @take = ForecasterTake.new(take_params)
    if @take.save
      redirect_to admin_forecaster_takes_path, notice: "Saved #{@take.source}'s take."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @take.update(take_params)
      redirect_to admin_forecaster_takes_path, notice: "Saved #{@take.source}'s take."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @take.destroy
    redirect_to admin_forecaster_takes_path, notice: "Removed."
  end

  private

  def set_take
    @take = ForecasterTake.find(params[:id])
  end

  def take_params
    params.expect(forecaster_take: [ :forecaster_name, :outlet_name, :url, :body, :region, :resort_slugs, :posted_on, :published ])
  end
end
