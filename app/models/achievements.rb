class Achievements
  Rule = Data.define(:key, :name, :description, :icon, :source, :threshold)

  CATALOG = [
    Rule.new("first_material", "蒐集はじめ", "蒐集（資料を集め保存すること）の第一歩を記録しました。", "landmark", "material.added", 1),
    Rule.new("first_transcription", "翻刻はじめ", "翻刻（資料の文字を読み取り活字に移すこと）を始めました。", "audio-lines", "transcription.created", 1),
    Rule.new("first_article", "初稿", "初稿（最初にまとめた原稿）となる記事を作りました。", "newspaper", "article.created", 1),
    Rule.new("first_comment", "初註", "註（本文を補う説明）の最初の一件を残しました。", "message-circle", "comment.posted", 1),
    Rule.new("first_like_given", "評者の目", "評者（価値を見定める人）として最初の賛意を示しました。", "heart", :likes_given, 1),
    Rule.new("first_like_received", "最初の賛辞", "成果に寄せられた最初の賛辞を受け取りました。", "heart", :likes_received, 1),
    Rule.new("materials_10", "蒐集家", "蒐集家として10点の資料を集め、記録を育てました。", "landmark", "material.added", 10),
    Rule.new("materials_50", "目録家", "目録（資料の所在と内容を示す一覧）を50点まで整えました。", "landmark", "material.added", 50),
    Rule.new("materials_100", "私設文書館", "100点の資料を守る私設文書館の規模に達しました。", "landmark", "material.added", 100),
    Rule.new("transcriptions_5", "写字生", "写字生のように5件の文字を丁寧に写し取りました。", "audio-lines", "transcription.created", 5),
    Rule.new("transcriptions_20", "筆耕", "筆耕（文字を書き写す仕事）として20件を積み重ねました。", "audio-lines", "transcription.created", 20),
    Rule.new("transcriptions_50", "翻刻師範", "50件の翻刻を重ね、読み解きと記録の師範となりました。", "audio-lines", "transcription.created", 50),
    Rule.new("articles_10", "執筆者", "10本の記事を執筆し、知見を読める形にまとめました。", "newspaper", "article.created", 10),
    Rule.new("articles_50", "編纂者", "編纂（資料を選び体系立ててまとめること）を50本重ねました。", "newspaper", "article.created", 50),
    Rule.new("likes_received_10", "定評", "定評（広く認められた評価）となる10件の賛意を得ました。", "heart", :likes_received, 10),
    Rule.new("likes_received_50", "泰斗", "泰斗（その分野で仰がれる人）として50件の賛意を得ました。", "heart", :likes_received, 50),
    Rule.new("streak_3", "連続開館3日", "文書館を3日続けて開き、記録を絶やしませんでした。", "flame", :streak, 3),
    Rule.new("streak_7", "無休の一週", "一週間連続で活動し、日々の整理を続けました。", "flame", :streak, 7),
    Rule.new("streak_30", "月間無休", "30日連続で活動し、ひと月にわたる記録を築きました。", "flame", :streak, 30)
  ].freeze

  class << self
    def display(key)
      rule = CATALOG.find { |candidate| candidate.key == key.to_s }
      return unless rule

      override = SiteSetting.instance.achievement_overrides.fetch(rule.key, {})
      rule.with(
        name: override.fetch("name", rule.name),
        description: override.fetch("description", rule.description),
        icon: override.fetch("icon", rule.icon)
      )
    end

    def sync(user)
      existing = user.achievements.pluck(:key).to_set

      CATALOG.group_by(&:source).flat_map do |source, rules|
        achieved_times = achieved_times(user, source, rules.map(&:threshold))
        rules.filter_map do |rule|
          next if existing.include?(rule.key)
          achieved_at = achieved_times[rule.threshold]
          next unless achieved_at

          user.achievements.create!(key: rule.key, achieved_at: achieved_at).tap do
            existing << rule.key
          end
        end
      end
    end

    private

    def achieved_times(user, source, thresholds)
      return streak_times(user, thresholds) if source == :streak

      records = source_records(user, source, thresholds.max)
      thresholds.to_h { |threshold| [ threshold, records[threshold - 1] ] }
    end

    def source_records(user, source, limit)
      scope = case source
      when :likes_given
        Like.where(reactor: user).where.not(id: user.likes_on_own_work.select(:id))
      when :likes_received
        user.received_likes
      else
        Activity.where(user: user, action: source)
      end
      scope.order(:created_at, :id).limit(limit).pluck(:created_at)
    end

    def streak_times(user, thresholds)
      events = Activity.where(user: user)
                       .where.not("action LIKE ?", "achievement.%")
                       .order(:created_at, :id)
                       .pluck(:created_at)
      days = events.group_by { |time| time.in_time_zone.to_date }
      first_times = {}
      run_length = 0
      previous_date = nil

      days.each do |date, times|
        run_length = previous_date == date - 1 ? run_length + 1 : 1
        thresholds.each do |threshold|
          first_times[threshold] ||= times.max if run_length >= threshold
        end
        previous_date = date
      end
      first_times
    end
  end
end
