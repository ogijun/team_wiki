require "test_helper"

class AchievementsTest < ActiveSupport::TestCase
  test "catalog contains every planned rule and only existing icons" do
    expected_keys = %w[
      first_material first_transcription first_article first_comment first_like_given first_like_received
      materials_10 materials_50 materials_100
      transcriptions_5 transcriptions_20 transcriptions_50
      articles_10 articles_50 likes_received_10 likes_received_50
      streak_3 streak_7 streak_30
    ]

    assert_equal expected_keys, Achievements::CATALOG.map(&:key)
    assert_empty Achievements::CATALOG.map(&:icon).uniq - %w[landmark audio-lines newspaper message-circle heart flame]
  end

  test "display overlays site settings one field at a time" do
    SiteSetting.instance.update!(
      achievement_overrides: {
        "first_material" => { "name" => "最初の資料", "icon" => "heart" }
      }
    )

    default = Achievements::CATALOG.find { |rule| rule.key == "first_material" }
    displayed = Achievements.display("first_material")

    assert_equal "最初の資料", displayed.name
    assert_equal default.description, displayed.description
    assert_equal "heart", displayed.icon
    assert_equal default.source, displayed.source
    assert_equal default.threshold, displayed.threshold
    assert_nil Achievements.display("unknown")
  end

  test "sync awards activity milestones at the event that reached each threshold" do
    user = create(:user)
    times = 10.times.map { |index| Time.zone.local(2026, 1, index * 2 + 1, 12) }
    times.each do |time|
      Activity.create!(user: user, action: "material.added", created_at: time, updated_at: time)
    end

    awarded = Achievements.sync(user)

    assert_equal %w[first_material materials_10], awarded.map(&:key)
    assert_equal times.first, awarded.find { |achievement| achievement.key == "first_material" }.achieved_at
    assert_equal times.last, awarded.find { |achievement| achievement.key == "materials_10" }.achieved_at
  end

  test "sync covers every non-streak source and excludes self likes received" do
    user = create(:user)
    other = create(:user)
    base = Time.zone.local(2026, 2, 1, 12)
    %w[transcription.created article.created comment.posted].each_with_index do |action, index|
      Activity.create!(user: user, action: action, created_at: base + index.hours, updated_at: base + index.hours)
    end

    given_target = create(:article, created_by: other)
    Like.create!(reactor: user, reactable: given_target, created_at: base + 3.hours, updated_at: base + 3.hours)
    own_article = create(:article, created_by: user)
    Like.create!(reactor: user, reactable: own_article, created_at: base + 4.hours, updated_at: base + 4.hours)
    received = Like.create!(reactor: other, reactable: own_article, created_at: base + 5.hours, updated_at: base + 5.hours)

    awarded = Achievements.sync(user)

    assert_equal %w[
      first_transcription first_article first_comment first_like_given first_like_received
    ], awarded.map(&:key)
    assert_equal received.created_at, awarded.find { |achievement| achievement.key == "first_like_received" }.achieved_at
  end

  test "sync does not award first like given for liking only the user's own article" do
    user = create(:user)
    own_article = create(:article, created_by: user)
    Like.create!(reactor: user, reactable: own_article)

    awarded = Achievements.sync(user)

    assert_not_includes awarded.map(&:key), "first_like_given"
    assert_not user.achievements.exists?(key: "first_like_given")
  end

  test "sync is idempotent and returns only newly awarded achievements" do
    user = create(:user)
    Activity.create!(user: user, action: "material.added")

    first = Achievements.sync(user)
    second = Achievements.sync(user)

    assert_equal [ "first_material" ], first.map(&:key)
    assert_empty second
    assert_equal 1, user.achievements.count
  end

  test "streak uses the first run to reach the threshold and ignores achievement activities" do
    user = create(:user)
    [ 1, 3, 4, 5, 10, 11, 12, 13 ].each do |day|
      time = Time.zone.local(2026, 3, day, 12)
      Activity.create!(user: user, action: "user.joined", created_at: time, updated_at: time)
    end
    achievement_time = Time.zone.local(2026, 3, 2, 12)
    Activity.insert_all!([
      {
        user_id: user.id, action: "achievement.earned", created_at: achievement_time,
        updated_at: achievement_time
      }
    ])

    awarded = Achievements.sync(user)
    streak = awarded.find { |achievement| achievement.key == "streak_3" }

    assert streak
    assert_equal Time.zone.local(2026, 3, 5, 12).to_date, streak.achieved_at.in_time_zone.to_date
    assert_not_includes awarded.map(&:key), "streak_7"
  end

  test "destroying a user destroys their achievements" do
    user = create(:user)
    Achievement.create!(user: user, key: "first_material", achieved_at: Time.current)

    assert_difference("Achievement.count", -1) { user.destroy! }
  end
end
