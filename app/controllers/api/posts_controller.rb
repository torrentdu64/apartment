module Api
  class PostsController < Api::BaseController
    def index
      render_json Post.order(created_at: :desc)
    end

    def create
      post = Post.create!(params.require(:post).permit(:title, :body))
      render_json post, status: :created
    end
  end
end
