export default function Problem() {
  return (
    <section className="py-20 bg-white">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold text-gray-900 mb-4">
            Why Alumni Engagement Matters for Indian Universities
          </h2>
          <p className="text-xl text-gray-600 max-w-3xl mx-auto">
            With 15,000+ Indian institutions, fragmented alumni networks are costing universities opportunities in placements, mentorship, and donations.
          </p>
        </div>

        <div className="grid md:grid-cols-3 gap-8 mb-16">
          <div className="bg-gradient-to-br from-red-50 to-red-100 p-8 rounded-xl border border-red-200">
            <div className="text-4xl font-bold text-red-600 mb-2">50,000+</div>
            <p className="text-gray-700">alumni across 15 Indian cities (launch partner example)</p>
          </div>
          <div className="bg-gradient-to-br from-orange-50 to-orange-100 p-8 rounded-xl border border-orange-200">
            <div className="text-4xl font-bold text-orange-600 mb-2">60%</div>
            <p className="text-gray-700">of Indian alumni are passive or disengaged</p>
          </div>
          <div className="bg-gradient-to-br from-green-50 to-green-100 p-8 rounded-xl border border-green-200">
            <div className="text-4xl font-bold text-green-600 mb-2">3x</div>
            <p className="text-gray-700">higher placement rate when alumni are engaged</p>
          </div>
        </div>

        <div className="grid md:grid-cols-2 gap-8">
          <div className="space-y-6">
            <h3 className="text-2xl font-bold text-gray-900">The Challenge</h3>
            <div className="space-y-4">
              <div className="flex items-start">
                <div className="w-2 h-2 bg-red-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">Alumni scattered across different cities, platforms, and time zones</p>
              </div>
              <div className="flex items-start">
                <div className="w-2 h-2 bg-red-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">No unified platform to connect students with alumni mentors</p>
              </div>
              <div className="flex items-start">
                <div className="w-2 h-2 bg-red-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">Missed job opportunities from alumni employers</p>
              </div>
              <div className="flex items-start">
                <div className="w-2 h-2 bg-red-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">Fragmented event management across regional chapters</p>
              </div>
              <div className="flex items-start">
                <div className="w-2 h-2 bg-red-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">Lost donation potential due to lack of engagement</p>
              </div>
            </div>
          </div>

          <div className="space-y-6">
            <h3 className="text-2xl font-bold text-gray-900">The Impact</h3>
            <div className="space-y-4">
              <div className="flex items-start">
                <div className="w-2 h-2 bg-green-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">Students miss out on mentorship from successful alumni</p>
              </div>
              <div className="flex items-start">
                <div className="w-2 h-2 bg-green-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">Placement rates suffer without alumni referrals</p>
              </div>
              <div className="flex items-start">
                <div className="w-2 h-2 bg-green-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">Regional chapters operate in silos, reducing impact</p>
              </div>
              <div className="flex items-start">
                <div className="w-2 h-2 bg-green-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">Institution loses connection with its most valuable asset</p>
              </div>
              <div className="flex items-start">
                <div className="w-2 h-2 bg-green-500 rounded-full mt-2 mr-4 flex-shrink-0"></div>
                <p className="text-gray-700">Research collaborations and networking opportunities are lost</p>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  )
}
